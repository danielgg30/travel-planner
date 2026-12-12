class Trip < ApplicationRecord
  belongs_to :user
  belongs_to :chat, optional: true

  validates :title, :destination, :itinerary, presence: true
  validates :estimated_cost, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
end
