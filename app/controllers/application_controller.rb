class ApplicationController < ActionController::Base
  include Authentication

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # AUTH-001: 로그인 자체를 제외한 모든 액션은 비인증 접근을 /login으로 되돌린다
  before_action :require_login
end
