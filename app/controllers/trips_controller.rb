class TripsController < ApplicationController
  include Paginatable

  def index
    @trips = paginate(current_user.trips.order(created_at: :desc, id: :desc), per_page: 12)
  end

  def show
    @trip = current_user.trips.find(params[:id])
  end

  def new
    message = find_message
    option_index = params[:option].to_i
    option = message.trip_options.fetch(option_index) { raise ActiveRecord::RecordNotFound }

    @chat = message.chat

    if (existing = saved_trip_for(message, option_index))
      redirect_to trip_path(existing), notice: "Esta opción ya estaba guardada."
      return
    end

    @trip = current_user.trips.new(
      title: option.title,
      destination: option.destination.presence || @chat.suggested_destination,
      itinerary: option.itinerary,
      estimated_cost: option.cost,
      source_message: message,
      source_option_index: option_index
    )
  end

  def create
    chat_id = params.dig(:trip, :chat_id).presence || params[:chat_id]
    @chat = current_user.chats.find(chat_id)
    @trip = current_user.trips.new(trip_params)
    @trip.chat = @chat
    message = source_message
    option_index = source_option_index

    if message && option_index
      @trip.source_message = message
      @trip.source_option_index = option_index

      if (existing = saved_trip_for(message, option_index))
        redirect_to trip_path(existing), notice: "Esta opción ya estaba guardada."
        return
      end
    end

    if @trip.save
      redirect_to trip_path(@trip), notice: "¡Viaje guardado!"
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    if message && option_index && (existing = saved_trip_for(message, option_index))
      redirect_to trip_path(existing), notice: "Esta opción ya estaba guardada."
    else
      raise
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

  def source_message
    return if params[:source_message_id].blank?

    Message.joins(:chat).where(chats: { user_id: current_user.id }).find_by(id: params[:source_message_id])
  end

  def source_option_index
    index = Integer(params[:source_option_index], exception: false)
    index if index && index >= 0
  end

  def saved_trip_for(message, option_index)
    current_user.trips.find_by(source_message_id: message.id, source_option_index: option_index)
  end

  def trip_params
    params.require(:trip).permit(:title, :destination, :itinerary, :estimated_cost)
  end
end
