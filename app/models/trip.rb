class Trip < ApplicationRecord
  belongs_to :user
  belongs_to :chat, optional: true
  belongs_to :source_message, class_name: "Message", optional: true

  validates :title, :destination, :itinerary, presence: true
  validates :estimated_cost, numericality: { greater_than_or_equal_to: 1, less_than_or_equal_to: 1_000_000 }, allow_nil: true
  validates :source_option_index, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
end
