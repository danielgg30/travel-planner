class MessagesController < ApplicationController
  def create
    chat = current_user.chats.find(params[:chat_id])
    content = params[:content].to_s.strip

    if content.blank?
      redirect_to chat, alert: "Escribe un mensaje."
      return
    end

    chat.messages.create!(role: "user", content: content)
    chat.messages.create!(role: "assistant", content: TripAssistant.new(chat).reply)

    redirect_to chat
  end
end
