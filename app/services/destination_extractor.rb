class DestinationExtractor
  # Palabra que empieza con mayúscula: los nombres propios de lugares.
  TOKEN = /\p{Lu}[\p{L}'’\-]*/.source
  # Lugar: artículo opcional en minúsculas y luego palabras propias,
  # permitiendo conectores como "de", "del", "la", "las" (Ciudad de México,
  # San Cristóbal de las Casas, Playa del Carmen).
  PLACE = "(?:la\\s+|el\\s+|las\\s+|los\\s+)?#{TOKEN}(?:\\s+#{TOKEN}|\\s+(?:(?:de|del|la|las|los|el)\\s+)+#{TOKEN}){0,4}"
  CANDIDATE = /(?<preposition>(?i:en|hacia|para|a))\s+(?<destination>#{PLACE})/u

  # "a", "hacia" y "en" suelen indicar el destino mejor que "para".
  PREPOSITION_PRIORITY = { "a" => 0, "hacia" => 1, "en" => 2, "para" => 3 }.freeze

  # Palabras capitalizadas que no son destinos.
  IGNORED_DESTINATIONS = %w[
    enero febrero marzo abril mayo junio julio agosto septiembre setiembre octubre noviembre diciembre
    lunes martes miércoles jueves viernes sábado domingo
    día días peso pesos mxn usd
  ].freeze

  STATES = [
    "Aguascalientes",
    "Baja California",
    "Baja California Sur",
    "Campeche",
    "Chiapas",
    "Chihuahua",
    "Coahuila",
    "Colima",
    "Durango",
    "Estado de México",
    "Guanajuato",
    "Guerrero",
    "Hidalgo",
    "Jalisco",
    "Michoacán",
    "Morelos",
    "Nayarit",
    "Nuevo León",
    "Oaxaca",
    "Puebla",
    "Querétaro",
    "Quintana Roo",
    "San Luis Potosí",
    "Sinaloa",
    "Sonora",
    "Tabasco",
    "Tamaulipas",
    "Tlaxcala",
    "Veracruz",
    "Yucatán",
    "Zacatecas"
  ].freeze

  CAPITALS = [
    "Aguascalientes",
    "Mexicali",
    "La Paz",
    "Campeche",
    "Tuxtla Gutiérrez",
    "Chihuahua",
    "Saltillo",
    "Colima",
    "Durango",
    "Toluca",
    "Guanajuato",
    "Chilpancingo",
    "Pachuca",
    "Guadalajara",
    "Morelia",
    "Cuernavaca",
    "Tepic",
    "Monterrey",
    "Oaxaca",
    "Puebla",
    "Querétaro",
    "Chetumal",
    "San Luis Potosí",
    "Culiacán",
    "Hermosillo",
    "Villahermosa",
    "Ciudad Victoria",
    "Tlaxcala",
    "Xalapa",
    "Mérida",
    "Zacatecas"
  ].freeze

  BEACHES = [
    "Cancún",
    "Playa del Carmen",
    "Tulum",
    "Puerto Vallarta",
    "Los Cabos"
  ].freeze

  OTHER_DESTINATIONS = [
    "Ciudad de México",
    "CDMX"
  ].freeze

  KNOWN_DESTINATIONS = (STATES + CAPITALS + BEACHES + OTHER_DESTINATIONS).uniq.freeze

  def self.normalize_for_lookup(text)
    ActiveSupport::Inflector.transliterate(text.to_s).downcase
  end

  NORMALIZED_DESTINATIONS = KNOWN_DESTINATIONS.to_h do |destination|
    [ normalize_for_lookup(destination), destination ]
  end.freeze

  # Busca cualquier destino conocido (sin distinguir mayúsculas ni acentos),
  # prefiriendo el nombre más largo cuando dos coinciden en el mismo lugar.
  DESTINATION_PATTERN = Regexp.union(
    NORMALIZED_DESTINATIONS.keys.sort_by { |destination| -destination.length }.map do |destination|
      /\b#{Regexp.escape(destination)}\b/
    end
  )

  def self.call(text)
    new(text).call
  end

  def initialize(text)
    @text = text.to_s
  end

  def call
    preposition_destination || known_destination
  end

  private

  def preposition_destination
    candidates.min_by do |preposition, _destination|
      PREPOSITION_PRIORITY.fetch(preposition, PREPOSITION_PRIORITY.size)
    end&.last
  end

  def known_destination
    match = normalized_text.match(DESTINATION_PATTERN)
    NORMALIZED_DESTINATIONS[match[0]] if match
  end

  def normalized_text
    @normalized_text ||= self.class.normalize_for_lookup(@text)
  end

  def candidates
    @text.scan(CANDIDATE).filter_map do |preposition, destination|
      normalized = normalize(destination)
      [ preposition.downcase, normalized ] if normalized.present?
    end
  end

  def normalize(destination)
    normalized = destination.to_s.strip.sub(/\A(?:la|el|las|los)\s+/, "")
    normalized = normalized.sub(/[[:punct:]]+\z/, "").strip
    return if IGNORED_DESTINATIONS.include?(normalized.downcase)

    normalized.presence
  end
end
