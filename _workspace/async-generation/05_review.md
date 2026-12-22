# Phase 5 리뷰 — AI 생성 비동기 전환 (2026-12-22, 절약 Reviewer)

## 판정: CHANGES_REQUESTED (BLOCKER 1, WARNING 2)

### BLOCKER-1 — pending 자동 갱신이 동작하지 않음 (PRD §4.2 L107 · §5 L117 위반)
- `app/views/fittings/show.html.erb:7` — `<meta name="turbo-refresh-interval" content="3">`은 Turbo에 존재하지 않는 메타다. 3초 폴링이 발생하지 않고, pending 화면은 잡 완료 후에도 수동 새로고침 전까지 스피너에 머문다.
- 근거 (소스/문서 3중 확인):
  1. 앱이 실제 서빙하는 번들(turbo-rails 2.0.23 → Turbo 8.0.23 minified): `turbo-refresh-interval` 문자열 부재. `getSetting` 호출 전체 = cache-control / refresh-method / refresh-scroll / root / view-transition / visit-control. `session.refresh()`의 유일 트리거는 `<turbo-stream action="refresh">`(서버 발행). setInterval은 progress bar trickle·cable poll에만 사용.
  2. 공식 hotwired/turbo v8.0.23 및 main `src/core/session.js` 직접 대조: interval 참조 부재.
  3. turbo-rails 2.0.23 `app/helpers/turbo/drive_helper.rb:51-86`: 지원 메타는 `turbo-refresh-method`(replace|morph)·`turbo-refresh-scroll`(reset|preserve) 2종이 공식 전부. 문서 정의상 refresh는 "Turbo가 현재 페이지를 replace visit으로 다시 로드할 때" 발생 — 클라이언트 주기 폴링 기능 자체가 없다.
- 영향: PRD §4.2 L107 "Turbo 주기 갱신(3초, morphing)으로 완료·실패를 자동 반영"·§5 L117 "완료 시 자동 전환" 미충족. `show.html.erb:56` "화면이 자동으로 갱신됩니다" 문구도 사실과 다름. 이번 전환의 핵심 UX(무한 폴링 방지 포함)가 미작동.
- 수정 방향 (택1):
  - (a) 서버 발행 refresh: 서비스가 completed/failed 저장 직후 `<turbo-stream action="refresh">` 브로드캐스트(예: `@session.broadcast_refresh_later`). 기존 `turbo-refresh-method=morph` 메타가 "어떻게" 렌더링할지 담당 — Turbo 표준 방식.
  - (b) 클라이언트 폴링: pending 한정 Stimulus 컨트롤러로 3초마다 현재 URL replace visit. "주기 갱신(3초)" 리터럴 명세 충족.
  - 공통: pending 한정 메타 주입 구조(무한 폴링 방지 의도)는 옳으므로 유지.

### WARNING-1 — 잡 인자 처리: nil 가드가 실제 경로에서 도달 불가
- `app/jobs/fitting_generation_job.rb:6-8` — 컨트롤러가 `perform_later(@fitting_session)`(레코드)를 넘기므로 ActiveJob은 GlobalID로 직렬화하고 perform은 FittingSession 인스턴스를 받는다(실증: `gid://golf-club-fitting/FittingSession/42`로 직렬화 확인, `where(id: record)`는 `id = <id>` SQL 생성 확인 — 동작은 함).
- 문제: 큐잉 후 수행 전 세션 삭제 시(index·show의 삭제 버튼이 pending에도 노출) 역직렬화 단계에서 `ActiveJob::DeserializationError`가 perform 이전에 발생 → L8 nil 가드는 죽은 코드. 재시도 루프는 없음(ApplicationJob에 retry_on 없음 → Solid Queue 자동 재시도 없음).
- 권장: ApplicationJob 기본 주석대로 `discard_on ActiveJob::DeserializationError` 추가. 파라미터명 `session_id`는 실제 타입과 불일치 — `perform_later(@fitting_session.id)`로 정수화하거나 `perform(session)`으로 일관화.

### WARNING-2 — 서비스가 모든 예외를 흡수하지 않음 (후속 과제)
- `lib/zai/client.rb:61` — 2xx 응답 바디가 비-JSON이면 `JSON::ParserError`가 클라이언트 rescue(L62, 네트워크 한정)와 서비스 rescue(ConnectionError/ApiError/RecordInvalid)를 모두 통과 → 잡이 실패하고 세션이 pending에 영구 고착(프록시가 200+HTML 반환 시 발생 가능).
- 재시도 루프 위험은 없음 확인(Solid Queue는 retry_on 선언 없으면 자동 재시도하지 않음). 서비스·클라이언트는 본 변경 범위 밖(무변경)이므로 별도 과제로: 클라이언트에서 파싱 오류를 ApiError로 매핑하거나 잡 레벨 `rescue => e`로 failed 마킹.

### 검증 통과 항목
1. PRD §4.2 정합(컨트롤러): `save`(pending) → `perform_later` → 즉시 리다이렉트 — L94·L100-101과 정확히 일치. 검증 실패 시 422 재렌더(ERR-INPUT-001) 유지.
2. ERR-AI 불변: 서비스·ZAI 클라이언트 무변경(git status 확인) — AI-001 상수, AI-002 credentials-only, AI-003 1회 재시도, ERR-AI-001~004 매핑 유지.
3. `yield :head`는 `application.html.erb:12` `<head>` 내부, 레이아웃 무변경.
4. index 배지: STATUSES 상수 불변, 뷰 한정 삼항 "생성 중"(PRD L107 충족). `status_badge_class` pending=else(스톤)로 수정 불필요.
5. 운영 전제: `config/deploy.yml:35` SOLID_QUEUE_IN_PUMA: true + `config/puma.rb:38` plugin 조건부 로드 — 충족.
6. 범위·회귀: 서비스·모델·AI 도메인·테스트 파일 무변경. `bundle exec rubocop` 46 files 0 offenses. `bin/rails test` 68 runs / **2 failures = 정확히 case13(notice 동기 가정)·case14(redirect 후 completed 가정)** — 브리핑의 예상 실패와 일치, 소스 버그 아님.
