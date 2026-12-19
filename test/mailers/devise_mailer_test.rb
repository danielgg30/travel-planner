require "test_helper"

class DeviseMailerTest < ActionMailer::TestCase
  test "reset password instructions use Mexican Spanish" do
    mail = Devise::Mailer.reset_password_instructions(users(:one), "token-de-prueba")

    assert_equal "Instrucciones para restablecer tu contraseña", mail.subject
    assert_includes mail.text_part.body.decoded, "Alguien solicitó un enlace para cambiar tu contraseña"
    assert_includes mail.html_part.body.decoded, "Cambiar mi contraseña"
  end
end
