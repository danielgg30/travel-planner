require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "shows the password policy on the registration form" do
    get new_user_registration_path

    assert_response :success
    assert_select "p.form-text", /Mínimo 16 caracteres/
    assert_select "p.form-text", /símbolo/
  end

  test "registers with a strong password" do
    assert_difference "User.count", 1 do
      post user_registration_path, params: {
        user: {
          email: "fuerte@example.com",
          password: "Abcdefgh1234567!",
          password_confirmation: "Abcdefgh1234567!"
        }
      }
    end

    assert_response :redirect
    assert User.exists?(email: "fuerte@example.com")
    assert_equal "¡Bienvenido! Tu cuenta se creó correctamente.", flash[:notice]
  end

  test "signs in with a Spanish flash" do
    user = User.create!(email: "login@example.com", password: "Abcdefgh1234567!")

    post user_session_path, params: { user: { email: user.email, password: "Abcdefgh1234567!" } }

    assert_redirected_to root_path
    assert_equal "Iniciaste sesión correctamente.", flash[:notice]
  end

  test "does not register a password without a symbol" do
    assert_no_difference "User.count" do
      post user_registration_path, params: {
        user: {
          email: "sin-simbolo@example.com",
          password: "Abcdefgh12345678",
          password_confirmation: "Abcdefgh12345678"
        }
      }
    end

    assert_response :unprocessable_entity
    assert_match(/símbolo/, response.body)
  end

  test "does not register a password shorter than 16 characters" do
    assert_no_difference "User.count" do
      post user_registration_path, params: {
        user: {
          email: "corta@example.com",
          password: "Abcdefgh123456!",
          password_confirmation: "Abcdefgh123456!"
        }
      }
    end

    assert_response :unprocessable_entity
    assert_match(/demasiado corta/, response.body)
  end
end
