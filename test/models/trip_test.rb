require "test_helper"

class TripTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "trip is valid with all required attributes" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.\nDía 2: Centro histórico.",
      estimated_cost: 5000
    )
    assert trip.valid?
  end

  test "trip requires title" do
    trip = Trip.new(
      user: @user,
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 5000
    )
    refute trip.valid?
    assert_includes trip.errors[:title], "no puede estar en blanco"
  end

  test "trip requires destination" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 5000
    )
    refute trip.valid?
    assert_includes trip.errors[:destination], "no puede estar en blanco"
  end

  test "trip requires itinerary" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      estimated_cost: 5000
    )
    refute trip.valid?
    assert_includes trip.errors[:itinerary], "no puede estar en blanco"
  end

  test "trip estimated_cost must be at least 1 MXN" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 0
    )
    refute trip.valid?
    assert_includes trip.errors[:estimated_cost], "debe ser mayor o igual a 1"
  end

  test "trip estimated_cost must not exceed 1,000,000 MXN" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 1_000_001
    )
    refute trip.valid?
    assert_includes trip.errors[:estimated_cost], "debe ser menor o igual a 1000000"
  end

  test "trip estimated_cost can be nil" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: nil
    )
    assert trip.valid?
  end

  test "trip estimated_cost accepts valid range boundaries" do
    [ 1, 5000, 1_000_000 ].each do |cost|
      trip = Trip.new(
        user: @user,
        title: "Viaje a Oaxaca",
        destination: "Oaxaca, México",
        itinerary: "Día 1: Llegada.",
        estimated_cost: cost
      )
      assert trip.valid?, "Expected #{cost} to be valid"
    end
  end

  test "trip belongs to user" do
    trip = Trip.new(
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 5000
    )
    refute trip.valid?
    assert_includes trip.errors[:user], "debe existir"
  end

  test "trip can reference the source message and option" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 5000,
      source_message: messages(:two),
      source_option_index: 0
    )

    assert trip.valid?
  end

  test "trip rejects a negative source option index" do
    trip = Trip.new(
      user: @user,
      title: "Viaje a Oaxaca",
      destination: "Oaxaca, México",
      itinerary: "Día 1: Llegada.",
      estimated_cost: 5000,
      source_message: messages(:two),
      source_option_index: -1
    )

    refute trip.valid?
    assert_includes trip.errors[:source_option_index], "debe ser mayor o igual a 0"
  end
end
