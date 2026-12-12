require "test_helper"

class TripSourceLinkerTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @message = messages(:two)
    @option = @message.trip_options.first
  end

  test "links an unlinked trip when there is a single matching option" do
    trip = build_trip(@option)

    result = TripSourceLinker.call

    assert_equal 1, result.linked
    assert_equal @message.id, trip.reload.source_message_id
    assert_equal 0, trip.source_option_index
  end

  test "skips ambiguous matches" do
    @user.chats.find(@message.chat_id).messages.create!(role: "assistant", content: @message.content)
    trip = build_trip(@option)

    result = TripSourceLinker.call

    assert_equal 0, result.linked
    assert_equal 1, result.ambiguous
    assert_nil trip.reload.source_message_id
  end

  test "does not link a source already used by another trip" do
    linked_trip = build_trip(@option)
    linked_trip.update!(source_message: @message, source_option_index: 0)
    duplicate_trip = build_trip(@option)

    result = TripSourceLinker.call

    assert_equal 0, result.linked
    assert_operator result.skipped, :>=, 1
    assert_nil duplicate_trip.reload.source_message_id
  end

  private

  def build_trip(option)
    @user.trips.create!(
      title: option.title,
      destination: "Oaxaca",
      itinerary: option.itinerary,
      estimated_cost: 750
    )
  end
end
