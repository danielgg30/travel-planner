class TripsController < ApplicationController
  def new
    message = find_message
    option = message.trip_options.fetch(params[:option].to_i) { raise ActiveRecord::RecordNotFound }

    @chat = message.chat
    @trip = current_user.trips.new(
      title: option.title,
      itinerary: option.itinerary,
      estimated_cost: option.cost
    )
  end

  def create
    @chat = current_user.chats.find(params[:chat_id])
    @trip = current_user.trips.new(trip_params)

    if @trip.save
      redirect_to chat_path(@chat), notice: "¡Viaje guardado!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  # Solo mensajes de chats del usuario actual.
  def find_message
    Message.joins(:chat).where(chats: { user_id: current_user.id }).find(params[:message_id])
  end

  def trip_params
    params.require(:trip).permit(:title, :destination, :itinerary, :estimated_cost)
  end
end
