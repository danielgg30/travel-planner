class AiReplyJob < ApplicationJob
  include ActionView::RecordIdentifier

  queue_as :default

  def perform(chat_id, user_message_id)
    chat = Chat.find(chat_id)
    user_message = chat.messages.find(user_message_id)

    # Solo responder si el mensaje de usuario sigue siendo el último del chat.
    return unless chat.messages.order(:created_at, :id).last == user_message

    mark_pending(chat)

    content = TripAssistant.new(chat).reply
    message = create_assistant_reply(chat, user_message, content)
    return unless message

    mark_idle(chat)
    broadcast_ai_status(chat)
    broadcast_append_message(chat, message)
  rescue TripAssistant::Error => e
    report_failure(chat, e)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error("AiReplyJob: #{e.message}")
  rescue StandardError => e
    report_failure(chat, e)
  end

  private

  def mark_pending(chat)
    chat.update!(ai_status: "pending", ai_error: nil, ai_requested_at: Time.current)
    broadcast_ai_status(chat)
  end

  def mark_idle(chat)
    chat.update!(ai_status: "idle", ai_error: nil)
  end

  # Evita respuestas duplicadas si dos jobs del mismo mensaje llegan a ejecutarse.
  def create_assistant_reply(chat, user_message, content)
    chat.with_lock do
      if chat.messages.order(:created_at, :id).last == user_message
        chat.messages.create!(role: "assistant", content: content)
      end
    end
  end

  def report_failure(chat, error)
    Rails.logger.error("AiReplyJob: #{error.class}: #{error.message}")
    return unless chat

    chat.update!(ai_status: "failed", ai_error: failure_message(error))
    broadcast_ai_status(chat)
  rescue StandardError => e
    # Si falla la notificación no queremos que el job vuelva a explotar.
    Rails.logger.error("AiReplyJob: no se pudo notificar el error: #{e.message}")
  end

  def failure_message(error)
    return Chat::DEFAULT_AI_ERROR unless Rails.env.local?

    "#{Chat::DEFAULT_AI_ERROR} (#{error.message})"
  end

  def broadcast_ai_status(chat)
    Turbo::StreamsChannel.broadcast_update_to(
      chat,
      target: dom_id(chat, :ai_status),
      partial: "chats/ai_status",
      locals: { chat: chat }
    )
  end

  def broadcast_append_message(chat, message)
    Turbo::StreamsChannel.broadcast_append_to(
      chat,
      target: dom_id(chat, :messages),
      partial: "messages/message",
      locals: { message: message, saved_trips: {} }
    )
  end
end
