# 01_plan.md — ZAI 클라이언트 + GenerateService (AI 도메인) · 피팅 화면 (FIT/UI) · 테스트 보강

작성: 2026-12-22 / 모드: **절약(lite)** / 규모: **Full** / 파이프라인: Phase 1→✋→2→3a→3b→4→5→6?→7→8→9

## 1. 작업 규모 판별 근거 (Full)

- 신규 도메인·외부 API 연동 (ZAI, AI-001~006) ✓
- 신규 컨트롤러·라우트·화면 3종 + Stimulus ✓ (파일 15건 내외)
- 비즈니스 로직 신규 구현 (프롬프트·파싱·재시도·트랜잭션 저장) ✓
- 테스트 보강 = Phase 7에서 수행 (서비스 stub + 요청 통합)

## 2. 범위 (PRD 근거)

- §4.2 피팅 엔드포인트·처리 흐름(L88-109), §5 UI 명세(L110-124), §6 ZAI API(L125-164), §7.4 AI-001~006(L192-200), §7.5 UI-001~003(L201-208), §8 ERR-AI-001~004(L209-221), §9 ZAI 상수(L233-241)
- 제외: 모델·마이그레이션(완료), seeds, 인증(완료)

## 3. Phase 순서 — Phase 3는 2단 직렬 위임

| Phase | 주체 | 내용 |
|---|---|---|
| 2 문서 현행화 | 오케스트레이터 | PRD AI/FIT/UI 명세 정합성 검증 (club_model_name 매핑은 §3.1에 이미 반영됨) |
| 3a 구현(AI) | developer-lite | lib/zai/client.rb → Fittings::GenerateService |
| 3b 구현(FIT/UI) | developer-lite | FittingsController → routes → 뷰 3종+partials → Stimulus → uibowl 참조 (직렬 — 3b가 3a 산출물 사용) |
| 4 코드 정리 | 오케스트레이터 | `bundle exec rubocop` |
| 5 리뷰 | reviewer-lite | git diff 전체, AI-001~006·FIT-001~004·UI-001~003·ERR 계열 검증 |
| 6 수정 | developer-lite | 리뷰 지시 반영 (지시 있을 때만) |
| 7 테스트 | tester-lite | 서비스 stub 테스트 + 요청 통합 테스트 (=테스트 보강 로드맵 항목) |
| 8 실행 검증 | 오케스트레이터 | 부팅 + `/up` + 화면 렌더 스모크 + 로그 분류 |
| 9 완료 보고 | 오케스트레이터 | 로드맵 3개 항목 체크, progress 리셋 |

## 4. 호출 예정 에이전트 (절약 모드)

- Phase 3a·3b·6: `golf-club-fitting-developer-lite` (Flash/low)
- Phase 5: `golf-club-fitting-reviewer-lite` (Flash/high, 읽기 전용) — 최초 effort 실측 1회
- Phase 7: `golf-club-fitting-tester-lite` (Flash/low) — 최초 effort 실측 1회

## 5. 변경 예상 파일

| # | 파일 | 변경 |
|---|---|---|
| 1 | `lib/zai/client.rb` | 신규 — MODEL/THINKING_LEVEL/DEFAULT_BASE_URL/TIMEOUT 상수, credentials 키, Net::HTTP(stdlib — 신규 gem 없음), Bearer, 60s 타임아웃 |
| 2 | `app/services/fitting/generate_service.rb` | 신규 — 프롬프트(JSON 스키마 강제)→호출→파싱→6종 완결 검증→1회 재시도→트랜잭션 6행 저장 |
| 3 | `app/controllers/fittings_controller.rb` | 신규 — index/new/create/show/destroy, `params.expect`, 검증 실패 422 재렌더 |
| 4 | `config/routes.rb` | root → fittings#index, `resources :fittings` (new/create/show/destroy) |
| 5 | `dashboards_controller.rb` + 뷰 | **삭제** (root 대체 — FIT/UI 목록이 대시보드 역할) |
| 6 | `app/views/fittings/index.html.erb` | 신규 — 최신순 목록, 입력 요약·상태 배지, 삭제 확인 대화상자 |
| 7 | `app/views/fittings/new.html.erb` | 신규 — 신체/골프 2섹션, 7필드 힌트(단위·범위·step), 구질 셀렉트 |
| 8 | `app/views/fittings/show.html.erb` | 신규 — 입력 요약 배지, 6 클럽 카드(스펙 표+피팅 근거), failed 시 error_message+재시도 안내 |
| 9 | `app/views/fittings/_club_fitting.html.erb` 등 partials | 신규 (개발자 재량) |
| 10 | `app/views/layouts/application.html.erb` | 헤더 — 타이틀·새 피팅 버튼·로그아웃 (기존 notice 배너 유지) |
| 11 | `app/javascript/controllers/loading_overlay_controller.js` + `index.js` | 신규/수정 — 제출 시 전체 화면 오버레이 |
| 12 | `app/javascript/controllers/hello_controller.js` | 삭제 (스캘레톤 정리) |
| 13~15 | (Phase 7) `test/services/fitting/generate_service_test.rb`, `test/integration/fitting_flow_test.rb`, fixtures | tester-lite 전담 |

## 6. 관련 Rule ID

- **AI-001** glm-5.3-flash + thinking low 고정 / **AI-002** 키는 credentials `zai.api_key`만 (미설정 → ERR-AI-001 조기 실패) / **AI-003** 파싱 실패 1회 재시도 → failed / **AI-004** 네트워크·타임아웃 failed + error_message, 예외 노출 금지 / **AI-005** JSON 스키마 강제 + clubs 6종 완결 검증(FIT-001) / **AI-006** ai_model 기록
- **FIT-002** 브랜드·모델·상세 스펙 + 피팅 근거 / **FIT-003** position 1~6 저장 순서 / **FIT-004** 영속 저장·재열람
- **ERR-AI-001~004** 사용자 문구 (PRD §8), **ERR-INPUT-001** 422+폼 재렌더
- **UI-001** 화면 전 uibowl MCP 참조 / **UI-002** Turbo·Stimulus 상태 전환 / **UI-003** 모바일 우선
- 컬럼 매핑: AI 응답 `model_name` → `club_fittings.club_model_name` (PRD §3.1 현행화 반영 — 이전 작업 결정)

## 7. 리스크와 검증 방법

| 리스크 | 대응 |
|---|---|
| 60초 동기 블로킹 (Puma 3스레드) | PRD §4.2 설계 수용(1인 앱) — 개발 환경 요청 타임아웃 확인, 로딩 오버레이로 UX 방어 |
| AI 응답에 마크다운 펜스/잡문자 포함 | 파서가 코드펜스 제거 등 방어 파싱 구현 + Tester 예외 케이스 |
| ZAI thinking 파라미터 실호출 미검증 | PRD 안내(공식 문서 기준)대로 구현 — **AI 실호출 금지**(전부 stub), 실호출 검증은 사용자 credentials 설정 후 별도 확인 단계 안내 |
| model_name 매핑 누락 | 3a·3b 브리핑에 명시 + 리뷰 확인 포인트 |
| credentials zai.api_key 미설정 상태 | ERR-AI-001 조기 실패가 설계 동작 — Phase 8에서 안내 확인, 실사용 전 사용자 설정 필요 |
| uibowl 조회 토큰 (lite) | 화면 3종 공통 패턴 위주로 3~4회 내외 조회 권장 |

## 8. 검증 명령어

```bash
bundle exec rubocop && bin/rails test   # Phase 4·7 (AI 실호출 없음 — 전부 stub)
bin/dev + /up 헬스체크 + 화면 스모크      # Phase 8
```

## 9. Git 처리

- 베이스라인 확보 완료(a1c1077 푸시됨, 트리 클린) — 별도 초기 커밋 불필요
- 구현 완료 후 커밋/푸시: 사용자 별도 요청 시 (기존 방침 동일)
- 산출물: `_workspace/ai-fitting-ui/`, 위임 로그는 `00_delegation_log.md` 계속 누적
