# 인증 세션 관리 횡단 관심사 — 모든 컨트롤러가 include하며(AUTH-001) 로그인 컨트롤러만 skip한다
module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :current_user, :logged_in?
  end

  def require_login
    redirect_to login_path, alert: "로그인이 필요합니다." unless logged_in?
  end

  def log_in(user)
    # AUTH-004: 세션 고정 공격 방어 — 로그인 성공 시 기존 세션을 파기하고 새 세션을 발급한다
    reset_session
    session[:user_id] = user.id
  end

  def log_out
    reset_session
    @current_user = nil
  end

  def current_user
    return @current_user if @current_user

    @current_user = User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def logged_in?
    current_user.present?
  end
end
