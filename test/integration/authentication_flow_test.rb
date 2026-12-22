require "test_helper"

# AUTH 도메인 요청 레벨 테스트 — 브리핑 케이스 4~11
# test 환경은 allow_forgery_protection = false라 CSRF 토큰 없이 form-urlencoded POST가 가능하다.
class AuthenticationFlowTest < ActionDispatch::IntegrationTest
  ADMIN_EMAIL = "admin@example.com"
  ADMIN_PASSWORD = "admin-password-123"
  VARIANT_LOGIN_EMAIL = "  Test@EXAMPLE.COM "
  NORMALIZED_PASSWORD = "normalized-password-123"
  LOGIN_FAILED_MESSAGE = "이메일 또는 비밀번호가 올바르지 않습니다"

  test "unauthenticated root redirects to login while /up stays public (AUTH-001)" do
    get root_path
    assert_response :redirect
    assert_redirected_to login_path

    follow_redirect!
    assert_response :success
    assert_includes response.body, "로그인이 필요합니다."

    get "/up"
    assert_response :success
  end

  test "valid credentials respond 303 and establish a logged-in state" do
    post login_path, params: { email: ADMIN_EMAIL, password: ADMIN_PASSWORD }
    assert_response :see_other
    assert_redirected_to root_path
    assert_equal "로그인되었습니다.", flash[:notice]

    get root_path
    assert_response :success
  end

  test "wrong password renders 422 with the guidance message exactly once" do
    post login_path, params: { email: ADMIN_EMAIL, password: "definitely-wrong" }
    assert_response :unprocessable_entity
    assert_login_failed_message_shown_once
  end

  test "unknown email renders the same 422 guidance (no account enumeration)" do
    post login_path, params: { email: "ghost@example.com", password: "whatever-password" }
    assert_response :unprocessable_entity
    assert_login_failed_message_shown_once
  end

  test "missing or blank email and password render 422 (ParameterMissing rescue)" do
    post login_path, params: { email: ADMIN_EMAIL }
    assert_response :unprocessable_entity

    post login_path, params: { password: ADMIN_PASSWORD }
    assert_response :unprocessable_entity

    post login_path, params: { email: "", password: "" }
    assert_response :unprocessable_entity

    post login_path, params: {}
    assert_response :unprocessable_entity
  end

  test "NUL byte password is absorbed as 422 instead of 500 (N1 regression)" do
    post login_path, params: { email: ADMIN_EMAIL, password: "a\0b" }
    assert_response :unprocessable_entity
    assert_login_failed_message_shown_once
  end

  test "case and whitespace variant email can log in (normalizes)" do
    post login_path, params: { email: VARIANT_LOGIN_EMAIL, password: NORMALIZED_PASSWORD }
    assert_response :see_other
    assert_redirected_to root_path

    get root_path
    assert_response :success
  end

  test "logged-in login page redirects to root and logout destroys the session (AUTH-004)" do
    sign_in_as_admin

    get login_path
    assert_response :see_other
    assert_redirected_to root_path

    delete logout_path
    assert_response :see_other
    assert_redirected_to login_path
    assert_nil session[:user_id]

    get root_path
    assert_response :redirect
    assert_redirected_to login_path
  end

  test "logout with an expired session lands idempotently on login without alerts" do
    delete logout_path
    assert_response :see_other
    assert_redirected_to login_path

    follow_redirect!
    assert_response :success
    assert_not_includes response.body, "로그인이 필요합니다."
    assert_not_includes response.body, 'role="alert"'
  end

  test "failed login alert renders inline exactly once without layout banner" do
    post login_path, params: { email: ADMIN_EMAIL, password: "definitely-wrong" }
    assert_response :unprocessable_entity

    assert_equal 1, response.body.scan(LOGIN_FAILED_MESSAGE).size
    assert_equal 1, response.body.scan('role="alert"').size
    # 로그인 화면은 레이아웃 alert 배너(bg-rose-700)를 opt-out한다 — 카드 인라인(bg-rose-50)만 표시
    assert_not_includes response.body, "bg-rose-700"
  end

  test "login notice renders in layout banner after redirect" do
    sign_in_as_admin
    follow_redirect!

    assert_response :success
    assert_includes response.body, "로그인되었습니다."
    assert_includes response.body, "bg-emerald-800"
  end

  private

  def sign_in_as_admin
    post login_path, params: { email: ADMIN_EMAIL, password: ADMIN_PASSWORD }
    assert_redirected_to root_path
  end

  def assert_login_failed_message_shown_once
    assert_equal 1, response.body.scan(LOGIN_FAILED_MESSAGE).size,
                 "ERR-AUTH-001 안내 문구는 정확히 1회 표시되어야 한다"
  end
end
