class TripsController < ApplicationController
  include Paginatable

  def index
    pagination = paginate(current_user.trips.order(created_at: :desc))
    @trips = pagination[:records]
    @trips_pagination = pagination
  end

  def show
    @trip = current_user.trips.find(params[:id])
  end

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
    @chat = current_user.chats.find(params[:trip][:chat_id] || params[:chat_id])
    @trip = current_user.trips.new(trip_params)
    @trip.chat = @chat

    if @trip.save
      redirect_to trip_path(@trip), notice: "¡Viaje guardado!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    current_user.trips.find(params[:id]).destroy
    redirect_to trips_path, notice: "Viaje eliminado.", status: :see_other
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
