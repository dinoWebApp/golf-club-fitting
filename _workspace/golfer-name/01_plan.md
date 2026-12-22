# 01_plan.md — 피팅 대상자 이름 입력 (golfer_name)

작성: 2026-12-22 / 모드: **절약(lite)** / 규모: **Full** / 파이프라인: Phase 1→✋→2→3→4→5→6?→7→8→9

## 1. 작업 규모 판별 근거 (Full)

- DB 스키마 변경 (`fitting_sessions.golfer_name` 컬럼 추가) ✓
- 변경 파일 7건 내외 (마이그레이션·모델·컨트롤러·뷰 3종·helper·테스트) ✓
- 신규 입력 규칙 (INPUT-009) ✓

## 2. 요구 (사용자)

- 세션 목록 행만 봐서는 누구의 피팅인지 알 수 없음 → **피팅 대상자 이름을 입력받아 목록·상세에 표시**

## 3. Phase 순서

| Phase | 주체 | 내용 |
|---|---|---|
| 2 문서 현행화 | 오케스트레이터 | **구현 전** PRD 반영: §3.1 컬럼, §4.2/§5 화면, §7.2 INPUT-009 신설 |
| 3 구현 | developer-lite | 마이그레이션 → 모델 → 컨트롤러 → 뷰 |
| 4 코드 정리 | 오케스트레이터 | rubocop |
| 5 리뷰 | reviewer-lite | diff 검증 |
| 6 수정 | developer-lite | 지시 시 |
| 7 테스트 | tester-lite | 모델 검증 + 통합(이름 포함 생성·목록 표시) |
| 8 실행 검증 | 오케스트레이터 | 부팅 + 헬스체크 |
| 9 완료 보고 | 오케스트레이터 | progress 리셋 |

## 4. 호출 예정 에이전트 (절약 모드)

developer-lite (Flash/low) · reviewer-lite (Flash/high) · tester-lite (Flash/low)

## 5. 변경 예상 파일

| # | 파일 | 변경 |
|---|---|---|
| 1 | `db/migrate/*_add_golfer_name_to_fitting_sessions.rb` | 신규 — `add_column :golfer_name, :string` (**null 허용** — 기존 행 id=14와의 호환, SQLite 무결점) |
| 2 | `app/models/fitting_session.rb` | INPUT-009 — presence + 길이 1~20자 + `normalizes :golfer_name` strip |
| 3 | `app/controllers/fittings_controller.rb` | strong params에 `:golfer_name` 추가 |
| 4 | `app/views/fittings/new.html.erb` | 첫 필드로 "피팅 대상자 이름" 추가 (신체 정보 섹션 위) |
| 5 | `app/views/fittings/index.html.erb` | 행에 이름 표시 (입력 요약 앞) |
| 6 | `app/views/fittings/show.html.erb` + helper | 입력 요약 배지에 이름 포함 |
| 7 | `db/schema.rb` | 마이그레이션 자동 |
| 8 | (Phase 7) 테스트 | tester-lite 전담 |

## 6. 관련 Rule ID

- **INPUT-009 (신설)**: 이름 필수, 1~20자, 앞뒤 공백 제거 — 누락 시 필드 단위 에러("필수 입력입니다")
- 표시: 목록·상세에 이름 우선 표기(FIT-004 재열람 맥락 강화)
- **프라이버시 원칙**: 이름은 AI 프롬프트에 **포함하지 않음** — 피팅 근거(FIT-002)는 신체 데이터만 인용, 개인정보 최소화

## 7. 리스크와 검증

| 리스크 | 대응 |
|---|---|
| null:false로 추가 시 기존 행(id=14)과 충돌 | nullable 컬럼 + 모델 presence 검증으로 해소(구현 선택 기록) |
| 기존 INPUT-001~008 회귀 | 테스트 전체 green 유지 |
| 이름이 AI 근거에 유출 | 브리핑·리뷰에서 프롬프트 미포함 확인 |

## 8. 검증 명령어

`bin/rails db:migrate` · `bundle exec rubocop` · `bin/rails test` · Phase 8 부팅+헬스체크

## 9. Git 처리

커밋/푸시는 사용자 요청 시. 산출물: `_workspace/golfer-name/`
