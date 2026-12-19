require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  test "should show the forgot password link on the sign in page" do
    get new_user_session_path

    assert_response :success
    assert_select "a", text: "¿Olvidaste tu contraseña?"
  end

  test "should get the new password form" do
    get new_user_password_path

    assert_response :success
    assert_select "h1", "Recupera tu contraseña"
    assert_select "input[name='user[email]']"
    assert_select "input[type='submit'][value='Enviar instrucciones']"
  end

  test "should get the edit password form" do
    get edit_user_password_path(reset_password_token: "token-de-prueba")

    assert_response :success
    assert_select "h1", "Cambia tu contraseña"
    assert_select "input[name='user[reset_password_token]'][value='token-de-prueba']"
    assert_select "input[name='user[password]']"
  end
end
