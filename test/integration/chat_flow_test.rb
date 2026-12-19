require "test_helper"
require "ostruct"

class ChatFlowTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  def setup
    @user = users(:one)
    sign_in @user

    @captured = nil
    @original_chat_method = RubyLLM.method(:chat)
  end

  teardown do
    RubyLLM.define_singleton_method(:chat, @original_chat_method)
  end

  test "flujo completo: crear chat, recibir opciones y guardar viaje" do
    RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
      @captured = { model: model, provider: provider, assume_model_exists: assume_model_exists }
      ChatFlowTest.fake_llm
    end)

    # 1. El usuario abre el formulario de nuevo chat
    get new_chat_path
    assert_response :success

    # 2. Envía su petición de viaje
    assert_difference "Chat.count", 1 do
      assert_difference "Message.count", 2 do
        perform_enqueued_jobs(only: AiReplyJob) do
          post chats_path, params: { message: { content: "Quiero viajar a Oaxaca 3 días con presupuesto de $15000" } }
        end
      end
    end

    chat = Chat.last
    assert_equal "idle", chat.ai_status
    assert_redirected_to chat_path(chat)
    follow_redirect!
    assert_response :success

    # 3. El chat tiene un mensaje del asistente con 3 opciones
    assistant_messages = chat.messages.where(role: "assistant")
    assert_equal 1, assistant_messages.count
    options = assistant_messages.first.trip_options
    assert_equal 3, options.size

    # 4. El usuario abre el formulario para guardar la primera opción
    get new_trip_path(message_id: assistant_messages.first.id, option: 0)
    assert_response :success

    # 5. Guarda el viaje
    assert_difference "Trip.count", 1 do
      post trips_path, params: {
        trip: {
          chat_id: chat.id,
          title: options[0].title,
          destination: "Oaxaca, México",
          itinerary: options[0].itinerary,
          estimated_cost: options[0].cost
        }
      }
    end

    trip = Trip.last
    assert_equal chat.id, trip.chat_id
    assert_equal @user.id, trip.user_id
    assert_redirected_to trip_path(trip)
    follow_redirect!
    assert_response :success
    assert_select "h1", options[0].title
  end

  def self.fake_llm
    llm = Object.new
    llm.define_singleton_method(:with_instructions) { |*| }
    llm.define_singleton_method(:add_message) { |*| }
    llm.define_singleton_method(:ask) do |*|
      OpenStruct.new(content: <<~CONTENT)
        Opción 1: Oaxaca cultural (aprox. $15000 MXN)
        Día 1: Llegada y centro histórico.
        Día 2: Monte Albán y mercados.

        Opción 2: Oaxaca naturaleza (aprox. $12000 MXN)
        Día 1: Hierve el Agua.
        Día 2: Árbol del Tule.

        Opción 3: Oaxaca gastronomía (aprox. $18000 MXN)
        Día 1: Mercado 20 de Noviembre.
        Día 2: Clase de cocina oaxaqueña.

        Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
      CONTENT
    end
    llm
  end
end
