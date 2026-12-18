class AiReplyJob < ApplicationJob
  include ActionView::RecordIdentifier

  queue_as :default

  def perform(chat_id, user_message_id)
    chat = Chat.find(chat_id)
    user_message = chat.messages.find(user_message_id)

    # Solo responder si el mensaje de usuario sigue siendo el último del chat.
    return unless chat.messages.order(:created_at, :id).last == user_message

    mark_pending(chat)

    # Mensaje del asistente vacío al inicio para recibir el streaming.
    assistant_message = create_empty_assistant_reply(chat, user_message)
    return unless assistant_message

    full_text = stream_reply(chat, assistant_message)

    # Guarda el texto completo y marca la respuesta como terminada.
    assistant_message.update!(content: full_text)
    mark_idle(chat)
    broadcast_ai_status(chat)

    # Renderiza el mensaje completo (tarjetas de opciones, etc.) vía Turbo Streams.
    broadcast_replace_message(chat, assistant_message)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error("AiReplyJob: #{e.message}")
  rescue StandardError => e
    discard_placeholder(chat, assistant_message)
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

  # Crea el mensaje del asistente vacío para que el frontend tenga una burbuja
  # a la que ir appendiendo los chunks mientras se generan.
  def create_empty_assistant_reply(chat, user_message)
    chat.with_lock do
      if chat.messages.order(:created_at, :id).last == user_message
        Message.create_streaming_placeholder!(chat)
      end
    end
  end

  def stream_reply(chat, assistant_message)
    streamed_text = +""
    returned_text = TripAssistant.new(chat).reply do |fragment|
      next if fragment.blank?

      streamed_text << fragment
      broadcast_chat_chunk(chat, fragment, message_id: assistant_message.id)
    end

    text = returned_text.to_s
    text = streamed_text if text.blank?
    raise TripAssistant::Error, "La IA respondió vacío" if text.blank?

    text
  end

  def broadcast_chat_chunk(chat, fragment, message_id:)
    ChatChannel.broadcast_to(
      chat,
      type: "chat_chunk",
      chat_id: chat.id,
      message_id: message_id,
      fragment: fragment
    )
  end

  def broadcast_replace_message(chat, message)
    Turbo::StreamsChannel.broadcast_replace_to(
      chat,
      target: dom_id(message),
      partial: "messages/message",
      locals: { message: message, saved_trips: {} }
    )
  end

  # Si la respuesta falla, elimina el mensaje vacío para no dejar una burbuja
  # huérfana y pide al cliente que la quite del DOM.
  def discard_placeholder(chat, message)
    return unless message&.persisted? && message.content.blank? && chat

    message.destroy!
    Turbo::StreamsChannel.broadcast_remove_to(chat, target: dom_id(message))
  rescue StandardError => e
    Rails.logger.error("AiReplyJob: no se pudo descartar el mensaje en streaming: #{e.message}")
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
end
