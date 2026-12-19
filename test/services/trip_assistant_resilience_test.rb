require "test_helper"
require "faraday"

class TripAssistantResilienceTest < ActiveSupport::TestCase
  VALID_RESPONSE = [
    "Opción 1: Playa (aprox. $1000 MXN)\nDía 1: descanso.",
    "Opción 2: Montaña (aprox. $2000 MXN)\nDía 1: senderismo.",
    "Opción 3: Ciudad (aprox. $1500 MXN)\nDía 1: museo.",
    "Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."
  ].join("\n\n").freeze

  class FakeResponse
    attr_reader :content

    def initialize(content)
      @content = content
    end
  end

  class FakeChunk
    attr_reader :content

    def initialize(content)
      @content = content
    end
  end

  class FakeLlm
    attr_accessor :response, :streamed_chunks

    def initialize(response)
      @response = response
    end

    def with_instructions(_instructions)
      self
    end

    def add_message(role:, content:)
      @messages ||= []
      @messages << [ role, content ]
    end

    def ask(_prompt)
      @streamed_chunks&.each { |fragment| yield FakeChunk.new(fragment) } if block_given?
      @response
    end
  end

  setup do
    @chat = chats(:one)
    @chat.messages.create!(role: "user", content: "Viaje a Oaxaca, 5 días")
  end

  test "uses ollama by default and takes the model from IA_MODEL" do
    with_env("IA_PROVIDER" => nil, "IA_MODEL" => "mimo-v2.6:latest", "GEMINI_MODEL" => nil) do
      with_chat_stub(FakeLlm.new(FakeResponse.new(VALID_RESPONSE))) do |captured|
        result = TripAssistant.new(@chat).reply

        assert_equal "ollama", captured[:provider]
        assert_equal "mimo-v2.6:latest", captured[:model]
        assert_equal true, captured[:assume_model_exists]
        assert_includes result, "Playa"
      end
    end
  end

  test "uses gemini when IA_PROVIDER is gemini" do
    with_env("IA_PROVIDER" => "gemini", "IA_MODEL" => "gemini-3.5-flash-lite", "GEMINI_MODEL" => nil) do
      with_chat_stub(FakeLlm.new(FakeResponse.new(VALID_RESPONSE))) do |captured|
        TripAssistant.new(@chat).reply

        assert_equal "gemini", captured[:provider]
        assert_equal "gemini-3.5-flash-lite", captured[:model]
        assert_equal false, captured[:assume_model_exists]
      end
    end
  end

  test "uses GEMINI_MODEL when it is configured for gemini" do
    with_env("IA_PROVIDER" => "gemini", "IA_MODEL" => "otro-modelo", "GEMINI_MODEL" => "gemini-modelo-configurado") do
      with_chat_stub(FakeLlm.new(FakeResponse.new(VALID_RESPONSE))) do |captured|
        TripAssistant.new(@chat).reply

        assert_equal "gemini-modelo-configurado", captured[:model]
      end
    end
  end

  test "falls back to the local default model when IA_MODEL is not set" do
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => nil, "GEMINI_MODEL" => nil) do
      with_chat_stub(FakeLlm.new(FakeResponse.new(VALID_RESPONSE))) do |captured|
        TripAssistant.new(@chat).reply

        assert_equal "llama3.2:1b", captured[:model]
      end
    end
  end

  test "raises an error when the AI returns fewer than three options" do
    incomplete = "Opción 1: Solo una opción (aprox. $1000 MXN)\nDía 1: descanso.\n\n" \
                 "Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."

    with_chat_stub(FakeLlm.new(FakeResponse.new(incomplete))) do
      error = assert_raises(TripAssistant::Error) { TripAssistant.new(@chat).reply }

      assert_includes error.message, "no devolvió las 3 opciones"
    end
  end

  test "sanitizes markdown in the AI response" do
    markdown = <<~CONTENT
      **Opción 1: Playa (aprox. $1000 MXN)**
      Día 1: descanso.

      Opción 2: # Montaña (aprox. $2000 MXN)
      Día 1: senderismo.

      Opción 3: Ciudad (aprox. $1500 MXN)
      Día 1: museo.

      Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
    CONTENT

    with_chat_stub(FakeLlm.new(FakeResponse.new(markdown))) do
      result = TripAssistant.new(@chat).reply

      refute_includes result, "**"
      refute_match(/^# /, result)
      assert_includes result, "Playa"
      assert_includes result, "Montaña"
      assert_includes result, "Ciudad"
    end
  end

  test "retries a failed call that has not streamed any content yet" do
    attempts = 0
    llm = FakeLlm.new(FakeResponse.new(VALID_RESPONSE))
    llm.define_singleton_method(:ask) do |_prompt|
      attempts += 1
      raise Faraday::Error, "conexión rechazada" if attempts == 1

      @response
    end
    assistant = TripAssistant.new(@chat)
    assistant.define_singleton_method(:sleep) { |_seconds| }

    with_chat_stub(llm) do
      result = assistant.reply

      assert_equal 2, attempts
      assert_includes result, "Playa"
    end
  end

  test "does not retry after a fragment was already sent to the client" do
    attempts = 0
    llm = FakeLlm.new(nil)
    llm.streamed_chunks = [ "Opción 1: Playa (aprox. $1000 MXN)\n" ]
    llm.define_singleton_method(:ask) do |_prompt, &block|
      attempts += 1
      block.call(FakeChunk.new("Opción 1: Playa (aprox. $1000 MXN)\n"))
      raise Faraday::Error, "conexión interrumpida"
    end
    assistant = TripAssistant.new(@chat)
    assistant.define_singleton_method(:sleep) { |_seconds| }

    with_chat_stub(llm) do
      assert_raises(TripAssistant::Error) { assistant.reply { |_fragment| } }
    end

    assert_equal 1, attempts
  end

  test "raises an error after exhausting retries" do
    attempts = 0
    llm = FakeLlm.new(nil)
    llm.define_singleton_method(:ask) do |_prompt|
      attempts += 1
      raise Faraday::Error, "servidor caído"
    end
    assistant = TripAssistant.new(@chat)
    assistant.define_singleton_method(:sleep) { |_seconds| }

    with_chat_stub(llm) do
      assert_raises(TripAssistant::Error) { assistant.reply }
    end

    assert_equal 4, attempts
  end

  test "does not retry a timeout and reports a friendly message" do
    attempts = 0
    llm = FakeLlm.new(nil)
    llm.define_singleton_method(:ask) do |_prompt|
      attempts += 1
      raise Timeout::Error
    end

    with_chat_stub(llm) do
      error = assert_raises(TripAssistant::Error) { TripAssistant.new(@chat).reply }

      assert_equal 1, attempts
      assert_includes error.message, "La IA tardó demasiado en responder"
    end
  end

  private

  def with_env(values)
    original = values.keys.index_with { |key| ENV[key] }
    values.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
    yield
  ensure
    original.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end

  def with_chat_stub(llm)
    original = RubyLLM.method(:chat)
    captured = {}
    RubyLLM.define_singleton_method(:chat) do |**arguments|
      captured.merge!(arguments)
      llm
    end

    yield captured
  ensure
    RubyLLM.define_singleton_method(:chat, original)
  end
end
