class TripSourceLinker
  Result = Struct.new(:linked, :ambiguous, :skipped, keyword_init: true)

  def self.call
    new.call
  end

  def call
    result = Result.new(linked: 0, ambiguous: 0, skipped: 0)

    Trip.where(source_message_id: nil).find_each do |trip|
      candidates = candidates_for(trip)

      if candidates.size == 1
        link(trip, candidates.first, result)
      elsif candidates.any?
        result.ambiguous += 1
      else
        result.skipped += 1
      end
    end

    result
  end

  private

  def link(trip, candidate, result)
    message_id, option_index = candidate

    if source_taken?(trip.user_id, message_id, option_index)
      result.skipped += 1
      return
    end

    trip.update_columns(source_message_id: message_id, source_option_index: option_index)
    result.linked += 1
  rescue ActiveRecord::RecordNotUnique
    result.skipped += 1
  end

  def candidates_for(trip)
    trip.user.chats.includes(:messages).flat_map do |chat|
      chat.messages.select { |message| message.role == "assistant" }.flat_map do |message|
        message.trip_options.each_with_index.filter_map do |option, index|
          next unless option.title.to_s.strip == trip.title.to_s.strip
          next unless option.itinerary.to_s.strip == trip.itinerary.to_s.strip

          [ message.id, index ]
        end
      end
    end.uniq
  end

  def source_taken?(user_id, message_id, option_index)
    Trip.exists?(user_id: user_id, source_message_id: message_id, source_option_index: option_index)
  end
end
