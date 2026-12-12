require "test_helper"

class MessageTest < ActiveSupport::TestCase
  test "user message returns no trip options" do
    assert_equal [], messages(:one).trip_options
  end

  test "assistant message without options returns empty" do
    assert_equal [], messages(:three).trip_options
  end

  test "assistant message with three options parses title, cost and itinerary" do
    options = messages(:two).trip_options

    assert_equal 3, options.size

    first = options.first
    assert_equal "Playa y cultura", first.title
    assert_equal "750", first.cost
    assert_includes first.itinerary, "Día 1: Llegada y recorrido por el centro."
    assert_includes first.itinerary, "Día 2: Playa principal y mercados."
  end

  test "parses cost with thousands separator and decimals" do
    options = messages(:four).trip_options

    assert_equal 1, options.size
    assert_equal "Económica", options.first.title
    assert_equal "2345.75", options.first.cost
  end

  test "only assistant messages expose trip options" do
    refute messages(:one).trip_options.any?
    assert messages(:two).trip_options.any?
    assert messages(:four).trip_options.any?
  end

  test "parses destination from option title" do
    options = messages(:six).trip_options

    assert_equal 1, options.size
    assert_equal "Alquiler de coche en Puebla", options.first.title
    assert_equal "Puebla", options.first.destination
  end

  test "destination is nil when title has no location" do
    options = messages(:two).trip_options

    assert_equal 3, options.size
    assert_nil options.first.destination
  end

  test "destroying a message nullifies its saved trips" do
    trip = trips(:one)
    trip.update!(source_message: messages(:two), source_option_index: 0)

    messages(:two).destroy

    assert_nil trip.reload.source_message_id
  end
end
