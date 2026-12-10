class ChatsController < ApplicationController
  def new
  end

  def create
    content = params[:content].to_s.strip

    if content.blank?
      redirect_to new_chat_path, alert: "Cuéntanos qué viaje quieres planear."
      return
    end

    chat = current_user.chats.create!(title: content.truncate(40))
    chat.messages.create!(role: "user", content: content)
    chat.messages.create!(role: "assistant", content: TripAssistant.new(chat).reply)

    redirect_to chat
  end

  def show
    @chat = current_user.chats.find(params[:id])
    @messages = @chat.messages.order(:created_at)
  end
end
