# 05_review.md — AUTH 도메인 구현 리뷰 (Full 파이프라인 Phase 5)

작성: 2026-12-22 / 검증 주체: Reviewer (읽기 전용) / 대상: `git diff HEAD` (베이스라인 7004b04) + untracked 신규 파일

## 판정: CHANGES_REQUESTED

AUTH 도메인이 종단 간 동작하지 않습니다. 관리자 계정을 만드는 seeds가 첫 실행에서 예외로 중단되고(BLOCKER 1), 계정이 있어도 POST /login이 항상 400입니다(BLOCKER 2). 둘 다 성공 경로를 실행해 보지 않아 누락됐습니다.

### BLOCKER

**1. `db/seeds.rb:10` — seeds 성공 경로가 항상 `ActiveRecord::RecordInvalid`로 실패 (AUTH-002, PRD §2.1 L47·§7.1 L170)**
- 원인: `User.find_or_create_by!(email: admin_email)`는 비밀번호 없이 `create!`를 시도합니다. `has_secure_password` 검증(`secure_password.rb:145-147`)이 `password_digest` 누락을 "Password can't be blank"로 막고, DB 컬럼도 `null: false`(마이그레이션 L5)입니다. L11 `admin.update!(password:)`에는 도달하지 않아 관리자 행이 만들어지지 않습니다.
- 실증: 실제 `db/seeds.rb`를 가짓 credentials 스텁 + 메모리 DB(실제 `schema.rb`·`User`)로 실행 → `ActiveRecord::RecordInvalid: Validation failed: Password can't be blank`, users=0.
- 수정(실증: 1회 실행 users=1, 재실행 users=1, authenticate 통과):

```ruby
admin = User.find_or_initialize_by(email: admin_email)
admin.password = admin_password
admin.save!
```

**2. `app/controllers/sessions_controller.rb:32` — `params.expect` 형태 오류로 모든 POST /login이 400 (PRD §4.1 L85, ERR-AUTH-001 §8 L213)**
- 원인: 설치된 Rails 8.1.4.1의 `expect`(`strong_parameters.rb:780-785`)에서 해시 형태 `email: :string`은 "`email`이 해시이고 그 내부 키를 허용"한다는 중첩 선언입니다. 폼이 보내는 평평한 스칼라 값은 통과하지 못해 `ActionController::ParameterMissing`이 발생합니다. 또한 이 버전은 여러 키를 해시가 아니라 위치값 배열로 반환하므로(`name, pies = params.expect(:name, pies: [...])`) `session_params[:email]`(L8)은 예외가 없어도 동작하지 않습니다.
- 실증: 부팅된 앱에 form-urlencoded POST /login(정답 자격증명) → 400, 컨트롤러 예외 `ActionController::ParameterMissing: param is missing or the value is empty or invalid: email`. `Parameters.new(email: "…", password: "…").expect(email: :string, password: :string)` 단독 호출도 동일 예외.
- 수정(실증: `expect(:email, :password)` → `["…", "…"]`, `authenticity_token`·`commit`은 무시됨). `session_params` 메서드는 삭제합니다.

```ruby
def create
  email, password = params.expect(:email, :password)
  user = User.find_by(email:)

  if user&.authenticate(password)
    log_in(user)
    redirect_to root_path, status: :see_other, notice: "로그인되었습니다."
  else
    login_failed
  end
rescue ActionController::ParameterMissing
  login_failed # 빈·누락 제출도 400 정적 페이지 대신 ERR-AUTH-001 + 422 재렌더
end

private

def login_failed
  flash.now[:alert] = "이메일 또는 비밀번호가 올바르지 않습니다"
  render :new, status: :unprocessable_entity
end
```

### WARNING

**3. `app/controllers/concerns/authentication.rb:13-14` — 로그인 시 세션 재발급 없음 (AUTH-004의 취지, 세션 고정 방어)**
- `log_in`은 `session[:user_id]`만 기록하고 `reset_session`은 `log_out`(L19)에만 있습니다. Rails는 로그인 시 세션 ID를 자동 갱신하지 않습니다. 현재 기본 CookieStore라 직접 악용은 어렵지만, 서버측 세션 저장소로 바뀌면 즉시 세션 고정에 노출됩니다. L18 주석은 로그아웃 reset을 "세션 고정 방어"로 설명하는데, 방어 지점은 로그인입니다.
- 수정: `log_in` 첫 줄에 `reset_session`. 이후 `sessions_controller.rb:12`의 `redirect_to …, notice:`가 실행되므로 notice는 유지됩니다.

**4. `app/models/user.rb:5-7` ↔ `sessions_controller.rb:8`·`db/seeds.rb:10` — 이메일 정규화 불일치 (AUTH-002 관련, 브리핑 2·5)**
- 검증은 대소문자를 구분하지 않는데 조회는 구분합니다. 실증: `find_by("Review-Admin@example.com")` → nil, 후행 공백 → nil. 반면 대소문자 변형 신규 저장은 "Email has already been taken"으로 막힙니다. 그 결과 credentials 이메일 표기(대소문자·공백)가 바뀌면 seeds가 `RecordInvalid`로 실패해 멱등성이 깨지고, 로그인은 정답인데 ERR-AUTH-001이 됩니다.
- 수정(실증: 대문자·후행 공백·전후 공백 모두 조회됨, 저장값은 downcase): `user.rb`에 `normalizes :email, with: ->(email) { email.strip.downcase }`

**5. `sessions_controller.rb:8-10` — 응답 시간으로 이메일 존재를 알 수 있음 (ERR-AUTH-001 단일 메시지의 취지)**
- 미존재 이메일이면 `user&.authenticate`가 bcrypt를 건너뜁니다. 실증(cost 12): 미존재 0.2–0.6ms vs 존재+오답 240–274ms.
- 수정: 미존재일 때도 미리 만들어 둔 더미 digest로 bcrypt 비교를 1회 실행한 뒤 false 처리.

**6. `app/views/layouts/application.html.erb:29-34` — `/login` 외 화면에서 alert가 표시되지 않음**
- 현재는 `require_login`만 alert를 설정하고 항상 `/login`에 착지하므로 유실되는 메시지는 없습니다. 다만 이후 단계에서 다른 화면의 `redirect_to …, alert:`가 조용히 사라집니다. 로그인 뷰에서 opt-out하는 방식으로 레이아웃이 alert를 기본 표시하는 편이 안전합니다.

**7. `sessions_controller.rb:2` — 미인증 `DELETE /logout`에 "로그인이 필요합니다." 에러 표시 (PRD §4.1 L86, 선택)**
- `destroy`가 보호 대상이라 세션이 만료된 뒤 로그아웃하면 로그인 카드의 에러 박스에 경고가 뜹니다(실증: 302 `/login` + alert). 종착지가 같으므로 `only: %i[new create destroy]`로 바꿔 로그아웃을 멱등하게 할 수 있습니다.

**8. `sessions_controller.rb:7` — 로그인 시도 횟수 제한 없음 (규칙 신설 필요, 비차단)**
- 설치된 Rails 8.1.4.1에 `rate_limit` DSL이 있습니다. PRD에 근거 규칙이 없으므로 AGENTS.md 문서 현행화 규칙에 따라 PRD 반영을 먼저 결정해야 합니다.
- 후속 과제로 연기 — 오케스트레이터 결정

### 확인 완료 (이상 없음)

- **AUTH-001**: ApplicationController 전역 `before_action` + SessionsController만 skip. 미인증 GET / → 302 `/login`, 미인증 DELETE /logout → 302 `/login`. `/up`은 `Rails::HealthController`라 미인증 200 — Kamal 헬스체크용이므로 유지가 맞습니다.
- **AUTH-003**: bcrypt digest만 저장. 소스·에러 메시지에 값 없음(seeds 조기 실패 메시지 L6은 키 이름만 출력). `filter_parameter_logging.rb`가 `:passw`·`:email` 필터. Brakeman 0 warnings.
- **AUTH-004**: `log_out` = `reset_session` + `@current_user` 해제. 삭제된 사용자 세션은 `find_by` nil로 로그아웃 처리(500 없음).
- **ERR-AUTH-001 문구**: PRD §8과 일치(`sessions_controller.rb:15`).
- **라우트·스키마**: root → `dashboards#show`, `/login` GET·POST, `/logout` DELETE, `/up` 유지. 마이그레이션과 `db/schema.rb` 일치. Rubocop 0 offenses.
- **UI-001~003**: 중앙 카드, 카드 내부 `role="alert"` 인라인, `max-w-sm` 모바일 우선.
- **기타**: 72바이트 초과 비밀번호는 예외 없이 `false`(bcrypt 3.1.22). 세션 쿠키 기본 `httponly; samesite=lax`. 스켈레톤(`allow_browser`·importmap·PWA 주석) 유지.

### 범위 외 참고

- `bin/setup`(신규 DB의 `db:prepare`)과 `bin/ci`(`config/ci.rb:4,12`)는 credentials 미설정 시 설계대로 실패합니다. GitHub Actions 워크플로는 seeds를 실행하지 않아 영향이 없습니다.
- `config/environments/production.rb:28,31`의 `assume_ssl`/`force_ssl`은 주석 상태입니다. 배포 단계에서 세션 쿠키 `Secure` 플래그를 확인해야 합니다.
- `db/schema.rb`는 untracked이라 커밋 시 포함해야 합니다.
- Phase 7 Tester는 "seeds 성공(stub credentials)"과 "POST /login 성공·실패"를 반드시 포함해야 합니다. 두 BLOCKER 모두 소스 정독만으로는 잡히지 않습니다.

---

## 재리뷰 (Phase 5 재검)

작성: 2026-12-22 / 검증 주체: Reviewer (읽기 전용) / 대상: Phase 6 수정분 (`git diff HEAD` + untracked 신규 파일) / 사전 판정: CHANGES_REQUESTED (BLOCKER 2 + WARNING 6)

### 판정: APPROVED

① **Rule ID 정합성**: BLOCKER 1·2 해소 확인. AUTH-001~004·ERR-AUTH-001 회귀 없음. WARNING 3~7이 지적 지점을 정확히 수정했고 부작용 없음. WARNING 8은 기록만 유지(후속 과제).
② **엣지케이스·에러 처리**: 도달 가능한 결함 없음. 비차단 권고 3건 — NUL 바이트 비밀번호 500(N1), `authenticated` 참·`user` nil 경로(N2), seeds 비문자열 비밀번호(N3).
③ **기존 타입·호출부 영향**: `log_in` 호출부는 `create` 1곳뿐이며 notice는 유지됨. `skip destroy`는 `require_login`만 제외하고 CSRF 검증은 유지. 이메일 정규화 영향권은 조회 2곳(create·seeds)뿐.
④ **판정: APPROVED** — 단, 본 리뷰어의 종단 간(e2e) 실증은 리뷰어 하네스 실패로 미수행(아래 BLOCKED 기록). Phase 7 Tester의 통합 테스트가 이를 대신 닫아야 함.

### 확인 결과

**1. BLOCKER 1 — `db/seeds.rb:11-13` 해소 (실증)**
- 메모리 DB + 가짓 credentials 스텁으로 실제 `db/seeds.rb` 실행. 최초 users=1, digest `$2a$12$`(cost 12), 평문 미포함, `authenticate(정답)` 참·(오답) 거짓.
- 재실행 users=1(동일 행). 대소문자·공백 변형 이메일이 같은 행에 매칭(저장값 불변). 비밀번호 변경 반영.
- credentials 누락·빈 값 → 기존 안내 메시지. 형식 오류 이메일 → `Validation failed: Email is invalid`. 어느 메시지에도 값이 없음(AUTH-003).

**2. BLOCKER 2 — `app/controllers/sessions_controller.rb:12` 해소 (소스 + 단위 실증)**
- 설치 actionpack 8.1.4.1 `strong_parameters.rb:780-785`: `expect`은 위치 키를 배열로 반환. 단위 호출 `Parameters.new(email:, password:).expect(:email, :password)` → `["…", "…"]`. 1차의 해시 형태는 같은 `ParameterMissing`을 재현.
- 누락·빈 값·공백·배열·해시형 → 모두 `ParameterMissing` → `:26`의 rescue로 422 ERR-AUTH-001. 숫자·boolean 비밀번호는 bcrypt가 거짓을 반환(예외 없음).
- 컨트롤러 액션 종단(리다이렉트·렌더 포함) 실행은 미수행 — 아래 BLOCKED 기록 참조.

**3. WARNING 3~7 각 수정**
- **3** `app/controllers/concerns/authentication.rb:15`: 설치 `action_dispatch/middleware/flash.rb`의 `reset_session` 재정의는 세션 파기 뒤 요청의 flash 캐시를 nil로 지움. `create`는 `log_in` 이후 `:21`에서 notice를 설정하므로 유지되고, 로그인 전 세션에 남아 있던 alert는 버려짐(바람직한 동작).
- **4** `app/models/user.rb:6`: 설치 소스(`active_model/attributes/normalization.rb`의 `NormalizedValueType#cast/#serialize`, `active_record/relation/query_attribute.rb`)와 실측 SQL 모두 조회 값 자동 정규화 확인. nil은 정규화를 건너뜀(NoMethodError 없음).
- **5** `sessions_controller.rb:7,17,42-44`: 두 경로 모두 cost 12. 단위 측정 224ms vs 223ms.
- **6** `app/views/layouts/application.html.erb:36` + `app/views/sessions/new.html.erb:4`: 뷰 본문이 레이아웃보다 먼저 렌더되어 `content_for?(:hide_flash_banner)`가 유효. 빌드 산출물에 배너 클래스 존재.
- **7** `sessions_controller.rb:3`: 콜백 인트로스펙션(development)으로 `verify_authenticity_token` before_action 유지 확인. 제외된 것은 `require_login`뿐.

**4. 오케스트레이터 지정 확인점 — `authenticated` 참이고 `user`가 nil인 경로 (`sessions_controller.rb:17-20`)**
- 도달 조건: 제출 비밀번호가 `SecureRandom.hex(32)`(256비트)로 만든 더미 digest와 일치해야 함. 더미 secret은 저장·응답에 노출되지 않음 → 실질적 도달 불가(2^-256).
- 현재 코드는 "`authenticated`가 참이면 `user`는 non-nil"이라는 암묵적 불변식에 의존함. 방어 코드가 필수는 아니나 2토큰으로 구조화 가능 — 권고 N2.

**5. 정적 분석·보안**
- Rubocop 7 files 0 offenses, Brakeman 0 warnings, `bin/rails test` 0 runs(테스트 미작성 — Phase 7 몫).
- 로그의 비밀번호는 `[FILTERED]`. 소스·`_workspace/`에 비밀값 리터럴 없음(AUTH-003).

### 비차단 권고 (WARNING)

**N1. `app/controllers/sessions_controller.rb:12,17,26` — NUL 바이트가 포함된 비밀번호에서 500**
- bcrypt 3.1.22 `Password#==`는 NUL 포함 문자열에 `ArgumentError: string contains null byte`를 던짐. 기존 사용자 경로와 더미 경로 모두 해당. `:26`의 rescue가 `ParameterMissing`만 덮어 500이 됨.
- 미인증 상태에서 누구나 트리거 가능. 데이터·인증·정보 유출 영향은 없고 두 경로가 같은 예외를 던지므로 이메일 열거도 없음. 1차 버전에서는 기존 이메일일 때만 500이었는데 Phase 6의 더미 비교가 두 경로를 일치시킴.
- 수정: `:12` 다음 줄에 `return login_failed if password.include?("\0")`.
- 확인 후 제외: 인코딩이 깨진 값은 Rails 8.1 `ParamBuilder`가 컨트롤러 도달 전 `InvalidParameterError`(400)로 차단 — 도달 불가.

**N2. `app/controllers/sessions_controller.rb:19` — `if authenticated` → `if authenticated && user`**
- 위 항목 4. 더미 비교가 참을 반환하도록 바뀌는 향후 수정(예: 타이밍 강제용 리팩터)에서도 500 로그인 경로가 생기지 않도록 불변식을 코드로 고정.

**N3. `db/seeds.rb:5-7` — credentials 비밀번호가 YAML 숫자·boolean이면 `NoMethodError`**
- 따옴표 없는 숫자 비밀번호 → Integer → `undefined method 'empty?' for an instance of Integer`. 값 노출 없는 조기 실패라 안전하지만 안내가 불친절함.
- 수정: 기존 blank 점검에 `is_a?(String)` 조건을 추가.

### 실증 범위 한계 — 서킷 브레이커 기록: BLOCKED (e2e 요청 레벨 실증 경로)

앱을 부팅해 실제 요청을 보내는 경로는 중단함. 아래 실패는 모두 리뷰어 하네스 문제이며, 앱 결함을 나타내는 증거는 하나도 없음. 실 credentials(`config/master.key`, `config/credentials.yml.enc`)와 실 DB는 생성·열람·접촉하지 않았고 작업 트리 변경도 없음.

- **경로 A — 미들웨어 스택 경유 요청**: ①·② 전 요청 403 — `Rack::MockRequest`가 `Host` 헤더를 넣지 않아 development의 HostAuthorization("Blocked hosts:")에서 차단. ③ 진단 후 `Host` 지정 → 500 `ActiveRecord::PendingMigrationError` — 메모리 DB가 커넥션마다 별도로 생성됨. ④ 코디네이터 통지 후 수정 하네스로 재시도 1회 → 리뷰어 스텁 오타(`:admin` 키 누락)로 seeds가 조기 실패.
- **경로 B — 컨트롤러 직접 호출**: ① 같은 스텁 오타. ② 하네스 setup 미호출. 여기서 중단.
- **규정 이탈 공지**: 규정은 2회 연속 실패 시 즉시 중단이지만, 경로 A에서 원인을 특정하며 2회를 더 시도한 뒤에 중단함.
- **대체 근거**: 모델 레벨(seeds·normalizes), 순수 젬 레벨(`params.expect`·bcrypt·타이밍), 콜백 인트로스펙션(CSRF), 소스 정독(flash·`reset_session`·레이아웃).

### Phase 7 Tester 필수 포함

- seeds 성공·멱등(스텁 credentials)
- POST /login 성공 303 + notice / 오답·누락·빈 값 422 + ERR-AUTH-001 문구 1회 / 대소문자·공백 이메일 로그인
- 로그아웃 후 미인증 상태, 미인증 로그아웃 멱등(경고 없음)
- 로그인 화면 alert 인라인 1회·배너 없음, 비-로그인 화면 alert 배너 표시
- N1 수정 시 NUL 비밀번호 422 회귀
