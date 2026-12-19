module TripsHelper
  def trip_cost(trip)
    return "Costo no estimado" if trip.estimated_cost.blank?

    "Aprox. #{number_to_currency(trip.estimated_cost, precision: 0)} MXN"
  end

  def trip_cover_slug(trip)
    text = [ trip.destination, trip.title ].compact.join(" ").downcase

    return "playa-cancun" if text.match?(/playa|cancún|cancun|tulum|caribe|puerto vallarta|los cabos|cabo|mar\b/)
    return "oaxaca-calle" if text.include?("oaxaca")
    return "cdmx-bellas-artes" if text.match?(/ciudad de méxico|ciudad de mexico|cdmx/)
    return "arqueologia-maya" if text.match?(/arque|ruinas|maya|chichén|chichen|teotihuac|monte albán|monte alban|palenque|uxmal/)
    return "gastronomia-mexicana" if text.match?(/gastronom|comida|mezcal|mercado|cocina/)
    return "naturaleza-canones" if text.match?(/naturaleza|selva|cañón|canon|cenote|sierra|cascada|barranca/)
    return "pueblo-san-miguel" if text.match?(/san miguel|guanajuato|puebla|querétaro|queretaro|taxco|pueblo/)

    "cultura-papel-picado"
  end
end
