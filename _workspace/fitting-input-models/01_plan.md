# 01_plan.md — FittingSession/ClubFitting 모델 + 마이그레이션 (INPUT 검증)

작성: 2026-12-22 / 모드: **절약(lite)** / 규모: **Full** / 파이프라인: Phase 1→✋→2→3→4→5→6?→7→8→9

## 1. 작업 규모 판별 근거 (Full)

- 신규 도메인 (피팅 입력·결과 데이터) ✓
- DB 스키마 변경 (`fitting_sessions`, `club_fittings` 테이블 2개 신규) ✓
- 변경 파일 6건 내외 ✓
- 비즈니스 로직 신규 구현 (INPUT-001~008 검증, enum 상수) ✓

## 2. 범위 (PRD 근거)

- PRD §3.1 테이블(L58-65), §3.2 관계(L66-71), §3.3 검증(L72-77), §7.2 INPUT-001~008(L174-184), §7.3 FIT-003(position)(L185-191), §9 상수(L222-241), §10 구현 순서 2번(L242-254)
- 제외: ZAI 클라이언트/GenerateService(AI 도메인), 컨트롤러/화면, 6행 완결성 보장(FIT-001 — 서비스 계층 몫, PRD §3.3 명시), seeds 변경 불필요

## 3. Phase 순서

| Phase | 주체 | 내용 |
|---|---|---|
| 2 문서 현행화 | 오케스트레이터 | PRD INPUT/데이터 모델 명세 정합성 최종 검증, 결과 기록 |
| 3 구현 | developer-lite | 마이그레이션 2개 → 모델 2개 + 검증. Full이므로 테스트 파일 생성 금지 |
| 4 코드 정리 | 오케스트레이터 | `bundle exec rubocop` |
| 5 리뷰 | reviewer-lite | git diff 진입점, INPUT-001~008·FIT-003·무결성 검증 |
| 6 수정 | developer-lite | 리뷰 지시 반영 (지시 있을 때만) |
| 7 테스트 | tester-lite | 모델 단위 테스트(정상/경계/예외) 작성·실행 |
| 8 실행 검증 | 오케스트레이터 | 부팅 + `/up` + 마이그레이션 적용 확인 |
| 9 완료 보고 | 오케스트레이터 | AGENTS.md 로드맵 갱신, progress.json 리셋 |

## 4. 호출 예정 에이전트 (절약 모드 프로필)

- Phase 3·6: `golf-club-fitting-developer-lite` (Flash/low)
- Phase 5: `golf-club-fitting-reviewer-lite` (Flash/high, 읽기 전용)
- Phase 7: `golf-club-fitting-tester-lite` (Flash/low)

## 5. 변경 예상 파일

| # | 파일 | 변경 |
|---|---|---|
| 1 | `db/migrate/*_create_fitting_sessions.rb` | 신규 — 표 아래 스키마 상세 참조 |
| 2 | `db/migrate/*_create_club_fittings.rb` | 신규 — 동일 |
| 3 | `app/models/fitting_session.rb` | 신규 — 상수 + INPUT-001~008 검증 |
| 4 | `app/models/club_fitting.rb` | 신규 — 상수 + 행 단위 검증 |
| 5 | `db/schema.rb` | 마이그레이션 자동 갱신 |
| 6 | (Phase 7) `test/models/*`, fixtures | tester-lite 전담 |

### 스키마 상세

- `fitting_sessions`: height_cm·weight_kg·age (integer, null:false), golf_experience_years·handicap·driver_head_speed_mph (decimal(4,1), null:false), ball_flight (string, null:false), status (string, null:false, default "pending"), ai_model (string, nullable — AI-006에서 서비스가 기록), error_message (text, nullable)
- `club_fittings`: fitting_session (references, null:false), club_type·brand·model_name (string, null:false), specs (json, null:false), reason (text, null:false — FIT-002 근거 필수), position (integer, null:false), **복합 유니크 인덱스 [fitting_session_id, position]** (FIT-003 순서 무결성을 DB 레벨에서 방어 — 리뷰에서 조정 가능)
- 관계: `FittingSession has_many :club_fittings, dependent: :destroy` / `ClubFitting belongs_to :fitting_session` (PRD §3.2, User와는 연관 없음)

## 6. 관련 Rule ID

- **INPUT-001** 7개 필드 전부 필수 — 누락 시 저장 차단 + 필드 단위 에러
- **INPUT-002~004** 키 130~220 / 몸무게 30~180 / 나이 10~100 (정수)
- **INPUT-005** 구력 0~50년, 0.5년 단위
- **INPUT-006** G핸디 -5.0~40.0
- **INPUT-007** 구질 enum 한정(BALL_FLIGHTS: slice/hook/fade/draw/straight)
- **INPUT-008** 헤드스피드 50~150mph, 0.1 단위
- **FIT-003** position 1~6 고정 순서 (행 단위 검증 + 유니크 인덱스)
- 상수: PRD §9 BALL_FLIGHTS/STATUSES/CLUB_TYPES (한국어 라벨 해시 — UI 단계에서 사용)

## 7. 리스크와 검증 방법

| 리스크 | 대응 |
|---|---|
| 0.5/0.1 단위 검증의 부동소수점 오차 (Float 나눗셈·modulo) | BigDecimal 기반 단위 검증 구현을 브리핑에 명시, Tester가 경계값(0.4/0.5/0.9/1.0 등) 테스트 |
| status 기본값 위치 (마이그레이션 vs 모델) | 마이그레이션 default "pending" 원칙, 결정을 03_implementation.md에 기록 |
| Rails `enum` 사용 시 상수 노출 형태 변화 | PRD §9 해시 상수 형태 유지(한국어 라벨), 검증은 inclusion으로 — UI 단계와의 호환 우선 |
| ClubFitting 단독 생성·6행 완결 | 행 단위 검증만 수행, 6행 완결은 PRD §3.3상 서비스 계층 몫 — 범위 초과 구현 금지 |

## 8. 검증 명령어

```bash
bin/rails db:migrate        # 마이그레이션 검증 (스키마 반영 확인)
bundle exec rubocop         # Phase 4
bin/rails test              # Phase 7 (tester-lite)
```

## 9. Git 처리

- 베이스라인·AUTH 커밋 존재(f0dbd14, origin 푸시됨) → 별도 초기 커밋 불필요
- 구현 완료 후 커밋/푸시: 사용자 별도 요청 시 (AUTH 작업과 동일 방침)
- 산출물 위치: `_workspace/fitting-input-models/` (이전 AUTH 산출물 보존), 위임 로그는 기존 `00_delegation_log.md`에 계속 누적
