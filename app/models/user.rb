class User < ApplicationRecord
  PASSWORD_COMPLEXITY_MESSAGE = "debe incluir al menos un número, una mayúscula, una minúscula y un símbolo"

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :chats, dependent: :destroy
  has_many :trips, dependent: :destroy

  validate :password_complexity, if: -> { password.present? }

  private

  def password_complexity
    return if password.match?(/\d/) &&
              password.match?(/[A-Z]/) &&
              password.match?(/[a-z]/) &&
              password.match?(/[^A-Za-z0-9\s]/)

    errors.add(:password, PASSWORD_COMPLEXITY_MESSAGE)
  end
end
