require "test_helper"

class TripsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = users(:one)
    sign_in @user
    @chat = chats(:one)
    @message_with_options = messages(:two) # assistant con 3 opciones
  end

  test "should get index" do
    get trips_path
    assert_response :success
    assert_select "button", text: "Eliminar", minimum: 1
  end

  test "paginates trips" do
    12.times do |i|
      @user.trips.create!(
        title: "Viaje #{i}",
        destination: "Oaxaca",
        itinerary: "Día 1: Llegada.",
        estimated_cost: 1000
      )
    end

    get trips_path
    assert_response :success
    assert_select ".card", count: 12
    assert_select ".pagination-info", text: /Página 1 de 2/

    get trips_path(page: 2)
    assert_response :success
    assert_select ".card", count: 1
    assert_select ".pagination-info", text: /Página 2 de 2/
    assert_select "a[rel='prev']"
  end

  test "should get new with valid message and option" do
    get new_trip_path(message_id: @message_with_options.id, option: 0)
    assert_response :success
    assert_select "input[name='trip[title]']"
    assert_select "input[name='trip[destination]'][value='Oaxaca']"
    assert_select "input[name='trip[estimated_cost]'][min='1'][max='1000000']"
    assert_select "textarea[name='trip[itinerary]']"
    assert_select "input[name='source_message_id'][value='#{@message_with_options.id}']"
    assert_select "input[name='source_option_index'][value='0']"
    assert_no_match(/no detectó el destino/, response.body)
  end

  test "should redirect to the existing trip when the option was already saved" do
    trip = trips(:one)
    trip.update!(source_message: @message_with_options, source_option_index: 0)

    get new_trip_path(message_id: @message_with_options.id, option: 0)

    assert_redirected_to trip_path(trip)
    assert_equal "Esta opción ya estaba guardada.", flash[:notice]
  end

  test "should prefer the destination detected in the assistant option" do
    get new_trip_path(message_id: messages(:six).id, option: 0)
    assert_response :success
    assert_select "input[name='trip[destination]'][value='Puebla']"
  end

  test "should not get new with invalid option index" do
    get new_trip_path(message_id: @message_with_options.id, option: 99)
    assert_response :not_found
  end

  test "should not get new from other user's message" do
    other_message = messages(:five) # pertenece a chat: two
    get new_trip_path(message_id: other_message.id, option: 0)
    assert_response :not_found
  end

  test "should create trip" do
    assert_difference "Trip.count", 1 do
      post trips_path, params: {
        trip: {
          title: "Mi viaje a Oaxaca",
          destination: "Oaxaca, México",
          itinerary: "Día 1: Llegada.\nDía 2: Centro histórico.",
          estimated_cost: "5000"
        },
        chat_id: @chat.id,
        source_message_id: @message_with_options.id,
        source_option_index: 0
      }
    end
    assert_redirected_to trip_path(Trip.last)
    assert_equal @message_with_options.id, Trip.last.source_message_id
    assert_equal 0, Trip.last.source_option_index
    follow_redirect!
    assert_response :success
    assert_select "h1", "Mi viaje a Oaxaca"
    assert_select "a", text: "Ver conversación original"
  end

  test "should not save the same option twice" do
    trip = trips(:one)
    trip.update!(source_message: @message_with_options, source_option_index: 0)

    assert_no_difference "Trip.count" do
      post trips_path, params: {
        trip: {
          title: "Intentando duplicar",
          destination: "Oaxaca, México",
          itinerary: "Día 1: Otra vez.",
          estimated_cost: "5000"
        },
        chat_id: @chat.id,
        source_message_id: @message_with_options.id,
        source_option_index: 0
      }
    end

    assert_redirected_to trip_path(trip)
    assert_equal "Esta opción ya estaba guardada.", flash[:notice]
  end

  test "should ignore a source message from another user" do
    other_message = messages(:five) # pertenece a chat: two

    assert_difference "Trip.count", 1 do
      post trips_path, params: {
        trip: {
          title: "Viaje a Puebla",
          destination: "Puebla, México",
          itinerary: "Día 1: Centro histórico.",
          estimated_cost: "4000"
        },
        chat_id: @chat.id,
        source_message_id: other_message.id,
        source_option_index: 0
      }
    end

    assert_nil Trip.last.source_message_id
  end

  test "should not create trip with invalid data" do
    assert_no_difference "Trip.count" do
      post trips_path, params: {
        trip: {
          title: "",
          destination: "",
          itinerary: "",
          estimated_cost: "-100"
        },
        chat_id: @chat.id
      }
    end
    assert_response :unprocessable_entity
  end

  test "should destroy own trip" do
    trip = trips(:one)
    assert_difference "Trip.count", -1 do
      delete trip_path(trip)
    end
    assert_redirected_to trips_path
    assert_equal "Viaje eliminado.", flash[:notice]
  end

  test "should link to the original conversation from the trip" do
    trip = trips(:one)
    trip.update!(source_message: @message_with_options, source_option_index: 0)

    get trip_path(trip)

    assert_response :success
    assert_select "a", text: "Ver conversación original"
  end

  test "should not destroy other user's trip" do
    trip = trips(:two)
    delete trip_path(trip)
    assert_response :not_found
    assert Trip.exists?(trip.id), "El trip de otro usuario no debería haberse eliminado"
  end
end
