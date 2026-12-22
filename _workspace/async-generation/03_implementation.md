# Phase 3 — AI 생성 비동기 전환 구현 (Developer, 절약 모드, Full 파이프라인)

날짜: 2026-12-22

## 변경 파일

| 파일 | 변경 |
|---|---|
| `app/jobs/fitting_generation_job.rb` | **신규**. `perform(session_id)` → find_by nil 가드 → `Fittings::GenerateService.call` 재사용(서비스 수정 없음). 주석에 524 원인(Cloudflare ~100초 vs AI 37~170초) 기록 |
| `app/controllers/fittings_controller.rb` | `create`: 동기 `GenerateService.call` → `FittingGenerationJob.perform_later` + 무조건 `redirect_to fitting_url(...), notice: "AI 피팅 생성을 시작했습니다."`. completed/failed 분기·reload 제거 |
| `app/views/layouts/application.html.erb` | 수정 불필요 — `<%= yield :head %>`가 이미 L12에 존재 |
| `app/views/fittings/show.html.erb` | pending 분기: "AI가 피팅을 생성하고 있습니다…" + 스피너 + "보통 1~2분 / 자동 갱신" 안내. pending일 때만 `content_for :head`로 `turbo-refresh-interval=3` + `turbo-refresh-method=morph` 메타 태그 주입(completed/failed는 주입하지 않아 갱신 정지) |
| `app/views/fittings/index.html.erb` | pending 배지를 뷰에서만 "생성 중"으로 표시(`STATUSES` 상수 불변, completed/failed는 기존 라벨 유지) |

## 결정 사항

1. **pending 배지 문구**: 기존 `STATUSES[:pending] = "대기"` 라벨은 비동기 맥락에서 수동 새로고침을 암시하므로, index 뷰에서 pending만 "생성 중"으로 표시하는 조건식 채택(상수 변경 없음 — show/공용 로직 영향 최소화).
2. **레이아웃**: `yield :head` 기존 존재 확인 → 무변경.
3. **Job 예외 처리**: GenerateService가 자체적으로 실패를 `failed` + `error_message`로 영속화(AI-003/004)하므로 Job은 재시도/예외 로깅을 추가하지 않음(서비스 계약 재사용).
4. **pending 뷰 검증 방식**: 컨트롤러 도달(로그인+서버 기동) 대신 ERB 소스 구조 검증으로 대체 — `content_for :head` 메타 태그가 pending 조건부로 존재하고 레이아웃 `yield :head`와 연결됨을 소스로 확인.

## 검증 결과

- `bundle exec rubocop`: **46 files inspected, no offenses**
- `bin/rails test`: **68 runs, 407 assertions, 2 failures, 0 errors**
  - 예상 실패(동기 가정 잔존 — Phase 7 테스트 갱신 대상, 소스 약화 없음):
    - `FittingFlowTest#test_case13` — notice가 "피팅이 완료되었습니다." → 실제 "AI 피팅 생성을 시작했습니다."
    - `FittingFlowTest#test_case14` — 즉시 리다이렉트 후 status가 "pending"(failed 확정 전)이므로 "failed" 기대 실패
- 자체 러너(일회성, 정리 완료): `FittingGenerationJob.perform_now` → `STATUS=completed CLUBS=6 AI_MODEL=glm-5.3-flash`. 실 ZAI 호출 1회. dev DB 검증 세션 2행 삭제 확인(REMAINING=0)

## 미해결 / 후속

- Phase 7(Tester): case13/14를 비동기 흐름(Job.perform_later stub, 리다이렉트 notice, pending 메타 태그)에 맞게 갱신 필요
- Production Solid Queue가 Puma 내 통합 운영(SOLID_QUEUE_IN_PUMA)이므로 잡 워커 추가 설정 불필요

## Phase 6 반영 (리뷰 BLOCKER-1 + WARNING-1/2)

1. **BLOCKER-1 — 서버 발행 refresh로 교체**: show.html.erb pending 분기에 `<%= turbo_stream_from @fitting_session %>` 추가, 존재하지 않는 `turbo-refresh-interval` 메타 제거(유효한 `turbo-refresh-method=morph`는 pending 한정 유지). 잡이 `session.reload` 후 `broadcast_refresh`로 completed/failed 양쪽 모두 스트림 발행 → pending 화면 자동 반영. "자동 갱신" 안내 문구는 이제 사실이므로 유지.
2. **WARNING-1**: `perform(session_id)` → `perform(fitting_session)`(GlobalID 직렬화 정합) + `discard_on ActiveJob::DeserializationError`(삭제된 세션 조용히 폐기, 기존 nil 가드 대체).
3. **WARNING-2 흡수(잡 레벨 안전망)**: `rescue StandardError` → `status: failed` + `ERR_MESSAGES.fetch(:parse_failed)` 저장 후 broadcast, 재raise 없음. 근거(주석 기록): 비동기 전환으로 서비스가 흡수하지 못한 예외(2xx 비-JSON 바디의 JSON::ParserError 등)라도 pending 고착 없이 반드시 종료 상태로 끝나야 함. 서비스·클라이언트는 미수정.

### 검증
- `bundle exec rubocop`: 46 files, no offenses
- `bin/rails test`: 68 runs, 407 assertions, 2 failures(case13/14 동기 가정) — Phase 3과 동일, 변화 없음
- 러너(실 ZAI 호출 1회, 임시 파일·DB 행 정리 완료 REMAINING=0): `perform_now` → `STATUS=completed CLUBS=6`, broadcast_refresh 호출 성공
- pending show ERB에 `turbo_stream_from @fitting_session` 행 포함(소스 구조 검증)
