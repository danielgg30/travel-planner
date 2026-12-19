class Chat < ApplicationRecord
  AI_STATUSES = %w[idle pending failed].freeze
  # Debe ser mayor que TripAssistant::IA_TIMEOUT_SECONDS para no mostrar un
  # error de "respuesta vencida" mientras el job todavía está transmitiendo.
  AI_PENDING_TIMEOUT = 6.minutes

  DEFAULT_AI_ERROR = "No se pudo generar la respuesta de la IA. Intenta de nuevo."
  STALE_AI_ERROR = "La IA no respondió a tiempo. Intenta de nuevo."

  belongs_to :user
  has_many :messages, dependent: :destroy
  has_many :trips, dependent: :nullify

  validates :title, presence: true
  validates :ai_status, inclusion: { in: AI_STATUSES }

  # Destino inferido del primer mensaje de usuario que lo mencione.
  def suggested_destination
    messages.where(role: "user").order(:created_at, :id).filter_map do |message|
      DestinationExtractor.call(message.content)
    end.first
  end

  # Oculta el sufijo "(id)" que agregaban las conversaciones antiguas.
  def display_title
    title.sub(/\s*\(\d+\)\z/, "")
  end

  def ai_pending?
    ai_status == "pending" && ai_requested_at.present? && ai_requested_at > AI_PENDING_TIMEOUT.ago
  end

  def ai_pending_stale?
    ai_status == "pending" && !ai_pending?
  end

  def ai_failed?
    ai_status == "failed" || ai_pending_stale?
  end

  def ai_error_message
    return unless ai_failed?

    ai_error.presence || (ai_pending_stale? ? STALE_AI_ERROR : DEFAULT_AI_ERROR)
  end
end
