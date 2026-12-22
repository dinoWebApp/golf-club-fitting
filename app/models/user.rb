class User < ApplicationRecord
  has_secure_password

  # 조회·로그인·seeds가 모두 같은 정규화 값을 보도록 저장 시점에 정규화한다.
  # (이메일 표기 변형이 있어도 로그인과 seeds 멱등 실행이 깨지지 않게 한다 — AUTH-002)
  normalizes :email, with: ->(email) { email.strip.downcase }

  # 관리자 1인 전용(AUTH-002) — 이메일은 로그인 식별자이자 중복 방지의 유일 수단
  validates :email, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP, message: :invalid }
end
