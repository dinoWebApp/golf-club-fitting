# Phase 5 리뷰 — AI 도메인 + FIT/UI 구현 검증 (2026-12-22, Reviewer Lite)

**판정: CHANGES_REQUESTED** (CRITICAL 2, WARNING 3)

독립 재검증: `bin/rails test` 43 runs / 241 assertions / 0 failures, `bundle exec rubocop` 42 files / 0 offenses (03a·03b 보고와 일치). dashboards/hello 잔여 참조 `grep -r` 0건. test/db/models/seeds 무변경. credentials에 `zai.api_key` 미설정 확인(값 미출력) — ERR-AI-001 경로가 이를 graceful 처리.

## CRITICAL

1. **app/views/fittings/new.html.erb:101 — 로딩 오버레이 미작동 (UI-002, PRD §4.2 3단계)**
   - `data-loading-overlay-target="overlay"` 요소가 `<form data-controller="loading-overlay">` **외부**(section 뒤 형제)에 있음. Stimulus 타깃 탐색은 컨트롤러 요소 범위로 한정(vendored stimulus-rails 1.3.4 소스 확인: `this.element.querySelectorAll` + `Missing target element` throw) → 제출 시 `this.overlayTarget`이 매번 예외를 던져 오버레이가 전혀 표시되지 않음. 최대 60초 대기 구간에서 무피드백 상태가 되어 PRD 명시 요건(제출 즉시 로딩 표시) 미충족.
   - 수정: 오버레이 div를 form 블록 내부로 이동(`form.submit` 뒤). `fixed inset-0`이라 DOM 위치와 무관하게 동작. 아울러 네트워크 실패 등 비정상 경로에서 `document.body`의 `overflow-hidden` 잔존을 막도록 컨트롤러 `disconnect()`에서 클래스 제거 추가 권장.

2. **app/services/fitting/generate_service.rb:84-88, 102 — specs 비해시 값 미검증 (AI-005/FIT-001 완결성)**
   - `extract_and_validate_clubs`가 `brand/model_name/reason`의 presence만 검사하고 `specs`의 타입을 검사하지 않음. AI가 specs를 문자열·숫자로 반환하면 `club["specs"] || {}`(L102)를 통과하고 ClubFitting presence 검증도 통과 → `completed`로 저장 → show 렌더 시 `_club_fitting.html.erb:15`의 `specs.each`에서 NoMethodError로 **완료 세션 상세가 영구 500**.
   - 수정: valid 조건에 `c["specs"].is_a?(Hash)` 추가 — 무효 시 기존 AI-003 재시도 → failed 흐름으로 정상 유도됨.

## WARNING

1. **lib/zai/client.rb:18 — thinking 파라미터 형식 미검증 (AI-001)**: `{"type": "enabled", "value": "low"}`가 ZAI 실제 스키마와 일치하는지는 오프라인 검증 불가(실호출 없음). 키 설정 후 1회 실호출 스모크(4xx 여부) 권장. 모델·low 고정 의도 자체는 상수로 잘 반영됨. — **[Phase 6] 사용자 credentials 설정 후 실호출 스모크 1회 권장 — 오케스트레이터 Phase 9 안내 예정**
2. **app/views/fittings/{index,show}.html.erb `l(..., format: :long)` — 영문 날짜 표기**: default_locale 미설정(en), rails-i18n 미포함 → "December 22, 2026 09:10" 식 표기. AGENTS "한국어 UI 문구" 컨벤션과 불일치 — `config.i18n.default_locale = :ko` + 로케일 파일 추가 권장.
3. **lib/zai/client.rb:13 주석 `AI-04` → `AI-004` 오타**: Rule ID 추적성 소소한 저하.

## 확인 사항 (문제 없음)

- AI-002/AUTH-003: 키는 credentials에서만, ApiError 메시지에 body 미포함, 서비스 로그는 status만(네티워크 예외 메시지는 로그 전용), filter_parameters 정상.
- AI-003: 파싱/완결성 실패 시에만 1회 재시도, 네트워크·API 오류는 재시도 없이 failed — PRD 부합.
- FIT-001: size==6 + club_type 집합 동일성으로 중복·누락·미지원 종목 차단. FIT-003: position은 CLUB_TYPES 고정 순서 + (session_id, position) unique index, 트랜잭션으로 6행+status 원자 저장(롤백 확인).
- AI-006: 성공/실패 모두 ai_model 기록(키 미설정은 호출 전 종료로 예외).
- AUTH-001: 전역 before_action, Fittings skip 없음, Sessions만 skip.
- ERR-AI-001~004·ERR-INPUT-001 문구/422/리다이렉트 PRD §4.2·§8 정확 일치. 삭제 확인 대화상자·삭제 후 / 리다이렉트 확인.
- Zeitwerk 인플렉터: 부팅 스모크(FittingsController 로딩 확인)로 정상 동작, 초기화 타이밍은 Rails 가이드 패턴과 일치.
