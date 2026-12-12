class ChatsController < ApplicationController
  include Paginatable

  class ChatStartForm
    include ActiveModel::Model
    attr_accessor :content
    validates :content, presence: true
    def to_model; self; end
    def persisted?; false; end
  end

  def index
    scope = current_user.chats.order(updated_at: :desc, id: :desc)
    @chats = paginate(scope, per_page: 10).includes(:messages)
  end

  def new
    @chat_start_form = ChatStartForm.new
    @chat_start_form.content = params[:prompt].to_s if params[:prompt].present?
  end

  def create
    content = params.dig(:message, :content).to_s.strip

    if content.blank?
      redirect_to new_chat_path, alert: "Cuéntanos qué viaje quieres planear."
      return
    end

    destination = DestinationExtractor.call(content)
    title = destination.present? ? "Viaje a #{destination}" : content.truncate(40)
    chat = current_user.chats.create!(
      title: title,
      ai_status: "pending",
      ai_requested_at: Time.current
    )
    message = chat.messages.create!(role: "user", content: content)

    AiReplyJob.perform_later(chat.id, message.id)
    redirect_to chat, notice: "Generando respuesta..."
  end

  def show
    @chat = current_user.chats.find(params[:id])
    @messages = @chat.messages.order(:created_at, :id).to_a
    message_ids = @messages.select { |message| message.role == "assistant" }.map(&:id)
    @saved_trips = current_user.trips.where(source_message_id: message_ids).index_by do |trip|
      [ trip.source_message_id, trip.source_option_index ]
    end
  end

  def destroy
    current_user.chats.find(params[:id]).destroy
    redirect_to chats_path, notice: "Conversación eliminada.", status: :see_other
  end

  def retry_ai
    @chat = current_user.chats.find(params[:id])
    last_message = @chat.messages.order(:created_at, :id).last

    unless last_message&.role == "user"
      redirect_to @chat, alert: "No hay una respuesta pendiente para reintentar.", status: :see_other
      return
    end

    if @chat.ai_pending?
      redirect_to @chat, alert: "La IA todavía está generando la respuesta.", status: :see_other
      return
    end

    @chat.update!(ai_status: "pending", ai_error: nil, ai_requested_at: Time.current)
    AiReplyJob.perform_later(@chat.id, last_message.id)
    redirect_to @chat, notice: "Reintentando respuesta...", status: :see_other
  end
end
