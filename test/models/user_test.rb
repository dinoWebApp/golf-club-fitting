require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "rejects user without password digest (has_secure_password)" do
    user = User.new(email: "digestless@example.com")

    assert_not user.save
    # Rails 8.1은 digest 누락 오류를 password 키에 담는다(secure_password.rb:146)
    assert_includes user.errors[:password], "can't be blank"
  end

  test "rejects blank email" do
    user = User.new(password: "password123")

    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
  end

  test "rejects malformed email" do
    user = User.new(email: "not-an-email", password: "password123")

    assert_not user.valid?
    assert_includes user.errors[:email], "is invalid"
  end

  test "rejects case-insensitive duplicate email" do
    # 픽스처 admin(admin@example.com)과 대소문자만 다른 이메일
    user = User.new(email: "ADMIN@EXAMPLE.COM", password: "password123")

    assert_not user.valid?
    assert_includes user.errors[:email], "has already been taken"
  end

  test "normalizes email to stripped lowercase on save and lookup" do
    user = User.create!(email: "  Test@EXAMPLE.ORG ", password: "password123")

    assert_equal "test@example.org", user.reload.email
    # 조회 측도 같은 정규화를 적용해 변형 이메일로 행을 찾을 수 있다
    assert_equal user, User.find_by(email: "  TEST@example.org ")
  end

  test "rejects duplicates against normalized email" do
    User.create!(email: "  Test@EXAMPLE.ORG ", password: "password123")
    duplicate = User.new(email: "TEST@example.org ", password: "password456")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:email], "has already been taken"
  end
end
