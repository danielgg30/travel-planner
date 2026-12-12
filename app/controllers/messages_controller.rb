class MessagesController < ApplicationController
  def create
    chat = current_user.chats.find(params[:chat_id])
    content = params[:message_form]&.[](:content).to_s.strip

    if content.blank?
      redirect_to chat, alert: "Escribe un mensaje."
      return
    end

    chat.messages.create!(role: "user", content: content)

    begin
      chat.messages.create!(role: "assistant", content: TripAssistant.new(chat).reply)
      redirect_to chat
    rescue TripAssistant::Error => e
      Rails.logger.error("TripAssistant: #{e.message}")
      redirect_to chat, alert: "No pudimos generar opciones. Intenta de nuevo."
    end
  end
end
