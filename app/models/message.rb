class Message < ApplicationRecord
  ROLES = %w[user assistant].freeze
  # "Opción N:" puede iniciar en cualquier parte del texto, pero una lista
  # numerada ("1.", "1)") solo cuenta si abre una línea. Así una frase como
  # "mercado de la 30. Regreso a Oaxaca." no se confunde con una opción nueva.
  OPTION_START = /(?:^[*# \t]*(?:Opci[oó]n[ \t]+\d+[ \t]*:?|\d+[.)]\s)|[*# \t]*Opci[oó]n[ \t]+\d+[ \t]*:?)/i

  TripOption = Struct.new(:title, :cost, :itinerary, :destination, keyword_init: true)

  belongs_to :chat, touch: true
  has_many :trips, foreign_key: :source_message_id, dependent: :nullify, inverse_of: :source_message

  # Marca temporal para permitir crear el mensaje vacío que recibe el streaming.
  attr_accessor :streaming_placeholder

  validates :content, presence: true, unless: :streaming_placeholder
  validates :role, inclusion: { in: ROLES }

  # Crea el mensaje del asistente vacío que actuará como marcador mientras llegan
  # los chunks del streaming. Solo esta creación inicial puede estar en blanco.
  def self.create_streaming_placeholder!(chat)
    message = new(chat: chat, role: "assistant", content: "")
    message.streaming_placeholder = true
    message.save!
    message.streaming_placeholder = false
    message
  end

  def trip_options
    return [] unless role == "assistant"

    # Quitar el ^ para permitir opciones en cualquier parte del texto (no solo inicio de línea).
    content.split(/(?=#{OPTION_START})/).filter_map { |block| build_option(block) }
  end

  private

  def build_option(block)
    return unless block.match?(/\A#{OPTION_START}/)

    block = block.sub(/\n+[*_ ]*Los costos son estimaciones.*\z/mi, "").strip
    header, *rest = block.lines
    header = header.sub(/#{OPTION_START}/, "").delete("*#").strip

    TripOption.new(
      title: header.sub(/\s*\(\s*aprox.*\z/i, "").strip,
      cost: parse_cost(header) || parse_cost_from_block(block),
      itinerary: rest.join.strip,
      destination: extract_destination(header)
    )
  end

  def parse_cost(text)
    raw = text[/\$\s*([\d.,]+)/, 1]
    return if raw.blank?

    raw.sub(/[.,]\z/, "").gsub(/[.,](?=\d{3}\b)/, "").delete(",")
  end

  # Intenta extraer el costo de cualquier parte del bloque si no está en el título.
  def parse_cost_from_block(block)
    return if block.blank?

    raw = block[/\$\s*([\d.,]+)/, 1]
    return if raw.blank?

    raw.sub(/[.,]\z/, "").gsub(/[.,](?=\d{3}\b)/, "").delete(",")
  end

  # Intenta extraer el destino del título de la opción (ej: "Alquiler de coche en Puebla" -> "Puebla").
  # Busca la última ocurrencia de "en", "a" o "de" seguida de 1-2 palabras.
  def extract_destination(text)
    return nil if text.blank?

    cleaned = text.sub(/\s*\(\s*aprox.*\z/i, "").strip
    words = cleaned.split

    # Buscar desde el final la última preposición seguida de destino
    words.each_with_index.reverse_each do |word, i|
      next unless word.downcase.match(/\A(en|a|de)\z/)

      dest_words = words[i + 1..i + 2].compact
      return dest_words.join(" ") unless dest_words.empty?
    end

    nil
  end
end
