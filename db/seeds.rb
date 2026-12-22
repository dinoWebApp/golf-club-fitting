# 관리자 계정 1행 보장(AUTH-002) — credentials에서만 값을 읽고, 절대 로그에 출력하지 않는다(AUTH-003)
admin_email = Rails.application.credentials.dig(:admin, :email)
admin_password = Rails.application.credentials.dig(:admin, :password)

# YAML에서 따옴표 없는 숫자·boolean은 String이 아니므로 has_secure_password 저장 전에 조기 실패시킨다
unless admin_email.is_a?(String) && admin_email.present? && admin_password.is_a?(String) && admin_password.present?
  raise "credentials에 admin.email / admin.password를 문자열(따옴표 포함)로 설정하세요 (bin/rails credentials:edit)"
end

# upsert: 존재하면 비밀번호를 credentials 기준으로 갱신해 관리자 1행과 로그인 가능 상태를 보장한다
# (find_or_create_by!는 비밀번호 없이 create!를 시도해 has_secure_password 검증으로 항상 실패한다)
admin = User.find_or_initialize_by(email: admin_email)
admin.password = admin_password
admin.save!
