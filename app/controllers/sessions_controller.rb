class SessionsController < ApplicationController
  # destroy도 skip한다 — 세션 만료 후 로그아웃도 경고 없이 /login으로 멱등하게 착지한다
  skip_before_action :require_login, only: %i[new create destroy]
  before_action :redirect_if_logged_in, only: :new

  # 미존재 이메일과의 비교용 더미 digest — 부팅 시 1회만 생성해 비용을 상수화한다
  DUMMY_PASSWORD_DIGEST = BCrypt::Password.create(SecureRandom.hex(32), cost: BCrypt::Engine.cost).to_s

  def new; end

  def create
    email, password = params.expect(:email, :password)

    # NUL 바이트는 bcrypt 비교에서 ArgumentError를 던져 500이 되므로 미인증 422로 흡수한다(ERR-AUTH-001)
    return login_failed if password.include?("\0")

    user = User.find_by(email:)

    # 미존재 이메일일 때도 bcrypt 비교를 1회 실행해
    # 응답 시간 차이로 계정 존재 여부를 유추할 수 없게 한다(ERR-AUTH-001)
    authenticated = user ? user.authenticate(password) : dummy_digest_matches?(password)

    # 더미 비교가 참이어도 user는 항상 존재해야 로그인된다 — 500 경로를 구조적으로 차단
    if authenticated && user
      log_in(user)
      redirect_to root_path, status: :see_other, notice: "로그인되었습니다."
    else
      # 사용자 열거를 막기 위해 어느 항목이 틀렸는지 구분하지 않는다(ERR-AUTH-001)
      login_failed
    end
  rescue ActionController::ParameterMissing
    # 빈·누락 제출도 400 정적 페이지 대신 ERR-AUTH-001 422 재렌더로 통일한다
    login_failed
  end

  def destroy
    log_out
    redirect_to login_path, status: :see_other
  end

  private

  def redirect_if_logged_in
    redirect_to root_path, status: :see_other if logged_in?
  end

  def dummy_digest_matches?(password)
    BCrypt::Password.new(DUMMY_PASSWORD_DIGEST) == password
  end

  def login_failed
    flash.now[:alert] = "이메일 또는 비밀번호가 올바르지 않습니다"
    render :new, status: :unprocessable_entity
  end
end
