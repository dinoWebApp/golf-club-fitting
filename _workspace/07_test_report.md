# 07_test_report.md — AUTH 도메인 테스트 (Full 파이프라인 Phase 7)

작성: 2026-12-22 / 검증 주체: Tester / 대상: User 모델 + 관리자 로그인(AUTH-001~004, ERR-AUTH-001) / 사전 상태: Phase 5 리뷰 CHANGES_REQUESTED → Phase 6 수정 → 재리뷰 APPROVED

## 판정: PASS

신규 테스트 21건(105 assertions) 전부 통과, 기존 스위트와 충돌 없음. 전체 스위트 green, Rubocop 0 offenses. **코드 버그 0건** — 재리뷰 비차단 권고 N1(NUL 바이트)·N3(Integer 비밀번호)의 수정분을 회귀 테스트로 닫았고, 리뷰어가 e2e 실증하지 못했던 POST /login 성공·실패 흐름을 요청 레벨에서 닫았다.

## 실행 결과

| 명령어 | 결과 |
|---|---|
| `bin/rails test` (전체) | 21 runs, 105 assertions, **0 failures, 0 errors, 0 skips** (~0.6s) |
| `bundle exec rubocop` | 32 files inspected, **no offenses detected** (`rubocop -a`로 67건 안전 수정 — 전부 신규 테스트 파일의 문자열 quote 스타일, 소스 무관) |

## 케이스 매핑 (브리핑 13건 → 테스트)

### 모델 — `test/models/user_test.rb` (6 tests)

| # | 브리핑 요건 | 테스트 | 결과 |
|---|---|---|---|
| 1 | password_digest 없이 저장 실패(has_secure_password) | `test_rejects_user_without_password_digest` | PASS |
| 2 | email presence / 형식 / uniqueness(case-insensitive) 위반 + 메시지 | `test_rejects_blank_email`, `test_rejects_malformed_email`, `test_rejects_case_insensitive_duplicate_email` — "can't be blank" / "is invalid" / "has already been taken" 각각 확인 | PASS ×3 |
| 3 | normalizes: 대문자+공백 저장 → strip+downcase, 조회 정규화, 중복 차단 | `test_normalizes_email_to_stripped_lowercase_on_save_and_lookup`, `test_rejects_duplicates_against_normalized_email` | PASS ×2 |

### 요청/통합 — `test/integration/authentication_flow_test.rb` (11 tests)

| # | 브리핑 요건 | 테스트 | 결과 |
|---|---|---|---|
| 4 | 미인증 GET / → 302 /login(AUTH-001), GET /up → 200 | `test_unauthenticated_root_redirects_to_login_while_up_stays_public` — redirect 후 alert 인라인 표시까지 확인 | PASS |
| 5 | POST /login 성공 → 303 / + notice + 로그인 상태 | `test_valid_credentials_respond_303_and_establish_a_logged_in_state` — flash[:notice] "로그인되었습니다." + 이후 GET / 200 | PASS |
| 6 | 오답 비밀번호 / 미존재 이메일 → 422 + 문구 정확 1회 | `test_wrong_password_renders_422_with_the_guidance_message_exactly_once`, `test_unknown_email_renders_the_same_422_guidance` | PASS ×2 |
| 7 | email/password 누락·빈 값 → 422 (ParameterMissing rescue) | `test_missing_or_blank_email_and_password_render_422` — password 누락 / email 누락 / 빈 값 / 빈 body 4변형 | PASS |
| 8 | **NUL 바이트 비밀번호 → 422**(N1 회귀, 500이면 실패) | `test_nul_byte_password_is_absorbed_as_422_instead_of_500` — `"a\0b"` + form-urlencoded %00 | PASS |
| 9 | 변형 이메일("  Test@EXAMPLE.COM ") 로그인 성공 | `test_case_and_whitespace_variant_email_can_log_in` — 픽스처 normalized 행(test@example.com) 대응 | PASS |
| 10 | 로그인 상태 GET /login → 303 /, DELETE /logout → 303 /login + 세션 파기(AUTH-004), 만료 세션 로그아웃 멱등(에러 alert 없음) | `test_logged_in_login_page_redirects_to_root_and_logout_destroys_the_session` (session[:user_id] nil + 이후 GET / 302), `test_logout_with_an_expired_session_lands_idempotently_on_login_without_alerts` | PASS ×2 |
| 11 | 실패 alert 카드 인라인 1회 + 레이아웃 배너 없음 / 성공 notice는 레이아웃 배너 | `test_failed_login_alert_renders_inline_exactly_once_without_layout_banner` (문구 1회 + `role="alert"` 1회 + `bg-rose-700` 부재), `test_login_notice_renders_in_layout_banner_after_redirect` (`bg-emerald-800` 배너 + 문구) — 응답 HTML 스캔 | PASS ×2 |

### seeds — `test/seeds/seeds_test.rb` (4 tests)

| # | 브리핑 요건 | 테스트 | 결과 |
|---|---|---|---|
| 12 | 최초 실행 users=1 + authenticate 통과 / 재실행 users=1(멱등, AUTH-002) | `test_first_run_creates_exactly_one_admin_whose_credentials_password_authenticates` (변형 표기 credentials → 저장값 lowercase 확인 + digest 평문 부재, AUTH-003), `test_second_run_keeps_exactly_one_admin_row` | PASS ×2 |
| 13 | credentials 미설정 / Integer 비밀번호 → 조기 실패 + 값 노출 없음 | `test_fails_fast_without_value_exposure_when_credentials_are_missing`, `test_fails_fast_without_value_exposure_when_password_is_an_integer` (N3 회귀) — 메시지에 이메일·값 미포함, users=0 | PASS ×2 |

seeds 테스트는 `Rails.application.credentials.dig`만 싱글턴 메서드로 교체하는 스텁 방식(`with_admin_credentials`, ensure로 복원)이며 실 credentials(master.key/credentials.yml.enc) 값은 생성·열람하지 않았다. 테스트 계정 비밀번호는 픽스처 내 자체 값.

## 발견 이슈 분류

### 코드 버그: 0건

- 재리뷰 BLOCKED였던 e2e 요청 경로가 전부 회색으로 닫힘: POST /login 성공 303·실패 422·NUL 422·변형 이메일 로그인·멱등 로그아웃·플래시 표기 모두 소스 동작과 일치.
- N1 수정(`password.include?("\0")` 조기 리턴)과 N3 수정(`is_a?(String)`)이 의도대로 동작함을 회귀 테스트로 확인.

### 테스트 이슈(작성 과정 오류): 2건 — 모두 수정 후 재실행 통과

1. **has_secure_password 오류 키 오판**: Rails 8.1(`activemodel-8.1.4.1/lib/active_model/secure_password.rb:146`)은 digest 누락 오류를 `:password_digest`가 아니라 **`:password` 키**에 `:blank`로 추가한다. 1차 실행에서 `errors[:password_digest]` 빈 배열로 1건 실패 → `errors[:password]`로 수정.
2. **픽스처 이메일 충돌**: 모델 테스트의 "  Test@EXAMPLE.COM "(→ test@example.com)이 픽스처 `normalized` 행(test@example.com)과 uniqueness 충돌로 2건 에러 → 테스트 전용 example.org 도메인으로 격리.

### 기존 테스트와의 충돌·중복

없음. 기존 스위트는 0 runs(테스트 미작성 상태)였으므로 본 테스트 21건이 전체 스위트다. 픽스처 `users.yml`(admin / normalized 2행) 추가가 기존 파일과 충돌하지 않는다.

## 추가로 손댄 파일

소스(app/, db/, config/)는 수정하지 않았다(파일 mtime으로 검증). 신규 추가 4파일:

- `test/fixtures/users.yml`
- `test/models/user_test.rb`
- `test/integration/authentication_flow_test.rb`
- `test/seeds/seeds_test.rb`

## 비고

- `params.expect` 통합 테스트: test 환경은 `allow_forgery_protection = false`(config/environments/test.rb:29)이므로 Rails 표준 관례대로 form-urlencoded POST(`post …, params:`)를 사용했다. 프로덕션 CSRF 검증(`verify_authenticity_token`)은 재리뷰가 콜백 인트로스펙션으로 이미 확인한 영역이라 본 테스트 범위가 아니다.
- 누락·빈 값 케이스(7번)는 `expect`가 ParameterMissing을 던지는 경로와 빈 값이 통과되어 dummy digest 비교로 떨어지는 경로 어느 쪽이든 422로 수렴하는 행위 계약으로 작성해 내부 구현 변화에 유연하다.
