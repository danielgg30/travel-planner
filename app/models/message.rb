class Message < ApplicationRecord
  ROLES = %w[user assistant].freeze
  OPTION_START = /[*# \t]*Opci[oó]n[ \t]+\d+[ \t]*:/i

  TripOption = Struct.new(:title, :cost, :itinerary, keyword_init: true)

  belongs_to :chat

  validates :content, presence: true
  validates :role, inclusion: { in: ROLES }

  def trip_options
    return [] unless role == "assistant"

    content.split(/^(?=#{OPTION_START})/).filter_map { |block| build_option(block) }
  end

  private

  def build_option(block)
    return unless block.match?(/\A#{OPTION_START}/)

    block = block.sub(/\n+[*_ ]*Los costos son estimaciones.*\z/mi, "").strip
    header, *rest = block.lines
    header = header.sub(/\A#{OPTION_START}/, "").delete("*#").strip

    TripOption.new(
      title: header.sub(/\s*\(\s*aprox.*\z/i, "").strip,
      cost: parse_cost(header),
      itinerary: rest.join.strip
    )
  end

  def parse_cost(text)
    raw = text[/\$\s*([\d.,]+)/, 1]
    return if raw.blank?

    raw.sub(/[.,]\z/, "").gsub(/[.,](?=\d{3}\b)/, "").delete(",")
  end
end
