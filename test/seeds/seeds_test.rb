require "test_helper"

# db/seeds.rb 테스트 — 실 credentials 값은 절대 읽지 않고 dig만 스텁한다(AI-002/AUTH-003)
class SeedsTest < ActiveSupport::TestCase
  SEEDS_PATH = Rails.root.join("db/seeds.rb").to_s
  SEED_EMAIL = "Seeds.Admin@EXAMPLE.COM" # 정규화 통합 검증을 위한 변형 표기
  SEED_PASSWORD = "seeds-password-123"
  STORED_SEED_EMAIL = "seeds.admin@example.com"

  setup do
    User.delete_all
  end

  test "first run creates exactly one admin whose credentials password authenticates" do
    with_admin_credentials(email: SEED_EMAIL, password: SEED_PASSWORD) do
      load SEEDS_PATH
    end

    assert_equal 1, User.count
    admin = User.find_by!(email: STORED_SEED_EMAIL)
    assert admin.authenticate(SEED_PASSWORD)
    assert_not admin.authenticate("totally-wrong")
    # AUTH-003: digest에는 평문이 남지 않는다
    assert_not_includes admin.password_digest, SEED_PASSWORD
  end

  test "second run keeps exactly one admin row (AUTH-002 idempotent)" do
    with_admin_credentials(email: SEED_EMAIL, password: SEED_PASSWORD) do
      load SEEDS_PATH
      load SEEDS_PATH
    end

    assert_equal 1, User.count
    assert User.find_by!(email: STORED_SEED_EMAIL).authenticate(SEED_PASSWORD)
  end

  test "fails fast without value exposure when credentials are missing" do
    error = assert_raises(RuntimeError) do
      with_admin_credentials(email: nil, password: nil) do
        load SEEDS_PATH
      end
    end

    assert_includes error.message, "credentials"
    assert_not_includes error.message, SEED_EMAIL
    assert_equal 0, User.count
  end

  test "fails fast without value exposure when password is an Integer (N3)" do
    integer_password = 987_654_321

    error = assert_raises(RuntimeError) do
      with_admin_credentials(email: SEED_EMAIL, password: integer_password) do
        load SEEDS_PATH
      end
    end

    assert_includes error.message, "credentials"
    assert_not_includes error.message, SEED_EMAIL
    assert_not_includes error.message, integer_password.to_s
    assert_equal 0, User.count
  end

  private

  # Rails.application.credentials.dig만 교체하고 테스트 후 반드시 복원한다
  def with_admin_credentials(email:, password:)
    credentials = Rails.application.credentials
    original_dig = credentials.method(:dig)
    stub_data = { admin: { email: email, password: password } }
    credentials.define_singleton_method(:dig) { |*keys| stub_data.dig(*keys) }
    yield
  ensure
    credentials.define_singleton_method(:dig, original_dig)
  end
end
