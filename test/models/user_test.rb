require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "is valid with a strong password" do
    user = build_user("Abcdefgh1234567!")

    assert user.valid?, user.errors.full_messages.inspect
  end

  test "requires at least 16 characters" do
    user = build_user("Abcdefgh123456!")

    refute user.valid?
    assert user.errors[:password].any? { |message| message.include?("demasiado corta") },
           user.errors.full_messages.inspect
  end

  test "requires a number" do
    user = build_user("Abcdefghijklmnop!")

    refute user.valid?
    assert_includes user.errors[:password], User::PASSWORD_COMPLEXITY_MESSAGE
  end

  test "requires an uppercase letter" do
    user = build_user("abcdefgh1234567!")

    refute user.valid?
    assert_includes user.errors[:password], User::PASSWORD_COMPLEXITY_MESSAGE
  end

  test "requires a lowercase letter" do
    user = build_user("ABCDEFGH1234567!")

    refute user.valid?
    assert_includes user.errors[:password], User::PASSWORD_COMPLEXITY_MESSAGE
  end

  test "requires a symbol" do
    user = build_user("Abcdefgh12345678")

    refute user.valid?
    assert_includes user.errors[:password], User::PASSWORD_COMPLEXITY_MESSAGE
  end

  test "does not count a space as a symbol" do
    user = build_user("Abcdefgh1234567 ")

    refute user.valid?
    assert_includes user.errors[:password], User::PASSWORD_COMPLEXITY_MESSAGE
  end

  private

  def build_user(password)
    User.new(
      email: "policy-#{SecureRandom.hex(4)}@example.com",
      password: password,
      password_confirmation: password
    )
  end
end
