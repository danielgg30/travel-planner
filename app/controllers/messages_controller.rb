class MessagesController < ApplicationController
  def create
    chat = current_user.chats.find(params[:chat_id])
    content = (params.dig(:message, :content) || params.dig(:message_form, :content)).to_s.strip

    if content.blank?
      redirect_to chat, alert: "Escribe un mensaje."
      return
    end

    if chat.ai_pending?
      redirect_to chat, alert: "La IA todavía está generando la respuesta. Espera un momento.", status: :see_other
      return
    end

    message = chat.messages.create!(role: "user", content: content)
    chat.update!(ai_status: "pending", ai_error: nil, ai_requested_at: Time.current)

    AiReplyJob.perform_later(chat.id, message.id)
    redirect_to chat, notice: "Generando respuesta..."
  end
end
