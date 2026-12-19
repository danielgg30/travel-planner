require "test_helper"

class MockLlmResponse
  attr_reader :content

  def initialize(content)
    @content = content
  end
end

class MockChunk
  attr_reader :content

  def initialize(content)
    @content = content
  end
end

class MockLlm
  attr_accessor :captured_messages, :streamed_chunks

  def initialize
    @captured_messages = []
    @streamed_chunks = []
  end

  def with_instructions(_instructions)
    self
  end

  def add_message(role:, content:)
    @captured_messages << [role, content]
  end

  def ask(_content)
    @streamed_chunks.each { |fragment| yield MockChunk.new(fragment) } if block_given?
    @response
  end

  def response=(r)
    @response = r
  end
end

class TripAssistantTest < ActiveSupport::TestCase
  VALID_RESPONSE = [
    "Opción 1: Playa (aprox. $500 MXN)\nDía 1: sol y arena.",
    "Opción 2: Cultura (aprox. $650 MXN)\nDía 1: museos.",
    "Opción 3: Aventura (aprox. $800 MXN)\nDía 1: senderismo.",
    "Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."
  ].join("\n\n").freeze

  setup do
    @chat = chats(:one)
    @chat.messages.create!(role: "user", content: "Viaje a Oaxaca, 5 días")
  end

  test "reply raises error when no user message to answer" do
    empty_chat = chats(:two)
    empty_chat.messages.create!(role: "assistant", content: "Hola")

    assert_raises TripAssistant::Error do
      TripAssistant.new(empty_chat).reply
    end
  end

  test "reply raises error when IA responds empty" do
    mock_llm = MockLlm.new
    mock_llm.response = MockLlmResponse.new("")

    original_chat = RubyLLM.method(:chat)
    RubyLLM.define_singleton_method(:chat) { |*_args| mock_llm }

    begin
      assert_raises TripAssistant::Error do
        TripAssistant.new(@chat).reply
      end
    ensure
      RubyLLM.define_singleton_method(:chat, original_chat)
    end
  end

  test "reply returns IA response" do
    ia_response = "Opción 1: Playa (aprox. $100 MXN)\nDía 1: sol y arena.\n\nOpción 2: Cultura (aprox. $150 MXN)\nDía 1: museos.\n\nOpción 3: Aventura (aprox. $200 MXN)\nDía 1: senderismo.\n\nLos costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."

    mock_llm = MockLlm.new
    mock_llm.response = MockLlmResponse.new(ia_response)

    original_chat = RubyLLM.method(:chat)
    RubyLLM.define_singleton_method(:chat) { |*_args| mock_llm }

    begin
      result = TripAssistant.new(@chat).reply
      assert_equal ia_response, result
      assert_includes result, "Playa"
      assert_includes result, "MXN"
    ensure
      RubyLLM.define_singleton_method(:chat, original_chat)
    end
  end

  test "reply includes previous messages in conversation" do
    # Agregar un mensaje de asistente previo y luego otro de usuario (el último se responde)
    @chat.messages.create!(role: "assistant", content: "Respuesta previa de la IA")
    @chat.messages.create!(role: "user", content: "Otro mensaje de usuario")

    mock_llm = MockLlm.new
    mock_llm.response = MockLlmResponse.new(VALID_RESPONSE)

    original_chat = RubyLLM.method(:chat)
    RubyLLM.define_singleton_method(:chat) { |*_args| mock_llm }

    begin
      TripAssistant.new(@chat).reply
    ensure
      RubyLLM.define_singleton_method(:chat, original_chat)
    end

    # Verificar que se pasaron los mensajes previos a la IA (todos excepto el último usuario)
    assert_includes mock_llm.captured_messages, [:user, "Viaje a Oaxaca, 5 días"]
    assert_includes mock_llm.captured_messages, [:assistant, "Respuesta previa de la IA"]
  end

  test "reply streams chunks through the block and returns the full response" do
    mock_llm = MockLlm.new
    mock_llm.streamed_chunks = [
      "Opción 1: Playa (aprox. $500 MXN)\nDía 1: sol y arena.\n\n",
      "Opción 2: Cultura (aprox. $650 MXN)\nDía 1: museos.\n\n",
      "Opción 3: Aventura (aprox. $800 MXN)\nDía 1: senderismo.\n\n" \
      "Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."
    ]
    mock_llm.response = MockLlmResponse.new(mock_llm.streamed_chunks.join)

    with_mocked_chat(mock_llm) do
      received = []
      result = TripAssistant.new(@chat).reply { |fragment| received << fragment }

      assert_equal mock_llm.streamed_chunks, received
      assert_equal mock_llm.streamed_chunks.join, result
    end
  end

  test "reply reports a friendly error when the AI exceeds the time limit" do
    mock_llm = MockLlm.new
    mock_llm.define_singleton_method(:ask) { |_content| raise Timeout::Error }

    with_mocked_chat(mock_llm) do
      error = assert_raises(TripAssistant::Error) { TripAssistant.new(@chat).reply }

      assert_equal "La IA tardó demasiado en responder (#{TripAssistant::IA_TIMEOUT_SECONDS}s). Intenta de nuevo.", error.message
    end
  end

  test "reply ignores a trailing blank assistant placeholder" do
    placeholder = Message.create_streaming_placeholder!(@chat)
    mock_llm = MockLlm.new
    mock_llm.response = MockLlmResponse.new(VALID_RESPONSE)

    with_mocked_chat(mock_llm) do
      result = TripAssistant.new(@chat).reply

      assert_equal VALID_RESPONSE, result
    end

    assert_equal "", placeholder.reload.content
  end

  private

  def with_mocked_chat(mock_llm)
    original_chat = RubyLLM.method(:chat)
    RubyLLM.define_singleton_method(:chat) { |*_args| mock_llm }
    yield
  ensure
    RubyLLM.define_singleton_method(:chat, original_chat)
  end
end
