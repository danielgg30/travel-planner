module TripsHelper
  def trip_cost(trip)
    return "Costo no estimado" if trip.estimated_cost.blank?

    "Aprox. #{number_to_currency(trip.estimated_cost, precision: 0)} USD"
  end
end
