class ChatsController < ApplicationController
  include Paginatable

  def new
    @message_form = MessageForm.new
  end

  def create
    content = params[:message_form]&.[](:content).to_s.strip

    if content.blank?
      redirect_to new_chat_path, alert: "Cuéntanos qué viaje quieres planear."
      return
    end

    chat = current_user.chats.create!(title: content.truncate(40))
    chat.messages.create!(role: "user", content: content)

    begin
      chat.messages.create!(role: "assistant", content: TripAssistant.new(chat).reply)
      redirect_to chat
    rescue TripAssistant::Error => e
      Rails.logger.error("TripAssistant: #{e.message}")
      redirect_to chat, alert: "No pudimos generar opciones. Intenta de nuevo."
    end
  end

  def show
    @chat = current_user.chats.find(params[:id])
    pagination = paginate(@chat.messages.order(created_at: :desc))
    @messages = pagination[:records]
    @messages_pagination = pagination
    @message_form = MessageForm.new
  end
end
