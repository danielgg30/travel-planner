require "test_helper"
require "ostruct"
require "faraday"

class TripAssistantTest < ActiveSupport::TestCase
  def setup
    @user = User.new(email: "test_assistant@example.com", password: "password123")
    @chat = Chat.new(id: 1, title: "Prueba", user: @user)

    @previous_message = Message.new(role: "assistant", content: "Respuesta previa")
    @user_message = Message.new(role: "user", content: "Quiero viajar a Oaxaca 3 días")

    # Simula que el chat ya tiene mensajes previos (responde a .order como un ActiveRecord::Relation)
    messages_rel = [@previous_message, @user_message]
    def messages_rel.order(*args); self; end
    def messages_rel.to_a; self; end
    @chat.define_singleton_method(:messages) { messages_rel }
  end

  def self.build_fake_llm
    llm = Object.new
    llm.define_singleton_method(:with_instructions) { |*| }
    llm.define_singleton_method(:add_message) { |*| }
    llm.define_singleton_method(:ask) do |*|
      OpenStruct.new(content: <<~CONTENT)
        Opción 1: Playa (aprox. $1000 MXN)
        Día 1: descanso.

        Opción 2: Montaña (aprox. $2000 MXN)
        Día 1: senderismo.

        Opción 3: Ciudad (aprox. $1500 MXN)
        Día 1: museo.

        Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
      CONTENT
    end
    llm
  end

  test "uses ollama provider and IA_MODEL when IA_PROVIDER is not set" do
    captured = nil
    with_env("IA_PROVIDER" => nil, "IA_MODEL" => "mimo-v2.6:latest") do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        captured = { model: model, provider: provider, assume_model_exists: assume_model_exists }
        TripAssistantTest.build_fake_llm
      end)

      result = TripAssistant.new(@chat).reply

      assert_equal "ollama", captured[:provider]
      assert_equal "mimo-v2.6:latest", captured[:model]
      assert_equal true, captured[:assume_model_exists]
      assert result.include?("Playa")
    end
  end

  test "uses gemini provider and IA_MODEL when IA_PROVIDER is gemini" do
    captured = nil
    with_env("IA_PROVIDER" => "gemini", "IA_MODEL" => "gemini-3.5-flash-lite") do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        captured = { model: model, provider: provider, assume_model_exists: assume_model_exists }
        TripAssistantTest.build_fake_llm
      end)

      TripAssistant.new(@chat).reply

      assert_equal "gemini", captured[:provider]
      assert_equal "gemini-3.5-flash-lite", captured[:model]
      assert_equal false, captured[:assume_model_exists]
    end
  end

  test "falls back to default model when IA_MODEL is not set" do
    captured = nil
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => nil) do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        captured = { model: model, provider: provider }
        TripAssistantTest.build_fake_llm
      end)

      TripAssistant.new(@chat).reply

      assert_equal "llama3.2:1b", captured[:model]
    end
  end

  test "raises error when LLM returns fewer than 3 options" do
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => "mimo-v2.6:latest") do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        llm = Object.new
        llm.define_singleton_method(:with_instructions) { |*| }
        llm.define_singleton_method(:add_message) { |*| }
        llm.define_singleton_method(:ask) do |*|
          OpenStruct.new(content: "Opción 1: Solo una opción (aprox. $1000 MXN)\nDía 1: descanso.\n\nLos costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.")
        end
        llm
      end)

      assert_raises TripAssistant::Error do
        TripAssistant.new(@chat).reply
      end
    end
  end

  test "sanitizes markdown in the LLM response" do
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => "mimo-v2.6:latest") do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        llm = Object.new
        llm.define_singleton_method(:with_instructions) { |*| }
        llm.define_singleton_method(:add_message) { |*| }
        llm.define_singleton_method(:ask) do |*|
          OpenStruct.new(content: <<~CONTENT)
            **Opción 1: Playa (aprox. $1000 MXN)**
            Día 1: descanso.

            Opción 2: # Montaña (aprox. $2000 MXN)
            Día 1: senderismo.

            Opción 3: Ciudad (aprox. $1500 MXN)
            Día 1: museo.

            Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
          CONTENT
        end
        llm
      end)

      result = TripAssistant.new(@chat).reply

      refute_match /\*\*/, result
      refute_match /^# /, result
      assert result.include?("Playa")
      assert result.include?("Montaña")
      assert result.include?("Ciudad")
    end
  end

  test "retries when LLM call fails and succeeds on second attempt" do
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => "mimo-v2.6:latest") do
      call_count = 0
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        llm = Object.new
        llm.define_singleton_method(:with_instructions) { |*| }
        llm.define_singleton_method(:add_message) { |*| }
        llm.define_singleton_method(:ask) do |*|
          call_count += 1
          if call_count == 1
            raise Faraday::Error.new("conexión rechazada")
          end
          OpenStruct.new(content: <<~CONTENT)
            Opción 1: Playa (aprox. $1000 MXN)
            Día 1: descanso.

            Opción 2: Montaña (aprox. $2000 MXN)
            Día 1: senderismo.

            Opción 3: Ciudad (aprox. $1500 MXN)
            Día 1: museo.

            Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
          CONTENT
        end
        llm
      end)

      result = TripAssistant.new(@chat).reply

      assert_equal 2, call_count
      assert result.include?("Playa")
    end
  end

  test "raises error when LLM call fails after max retries" do
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => "mimo-v2.6:latest") do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        llm = Object.new
        llm.define_singleton_method(:with_instructions) { |*| }
        llm.define_singleton_method(:add_message) { |*| }
        llm.define_singleton_method(:ask) do |*|
          raise Faraday::Error.new("servidor caído")
        end
        llm
      end)

      assert_raises TripAssistant::Error do
        TripAssistant.new(@chat).reply
      end
    end
  end

  test "raises error when LLM call times out" do
    with_env("IA_PROVIDER" => "ollama", "IA_MODEL" => "mimo-v2.6:latest") do
      RubyLLM.define_singleton_method(:chat, ->(model:, provider:, assume_model_exists:) do
        llm = Object.new
        llm.define_singleton_method(:with_instructions) { |*| }
        llm.define_singleton_method(:add_message) { |*| }
        llm.define_singleton_method(:ask) do |*|
          raise Timeout::Error
        end
        llm
      end)

      assert_raises TripAssistant::Error do
        TripAssistant.new(@chat).reply
      end
    end
  end

  private

  def with_env(env_vars)
    original = env_vars.each_with_object({}) { |(k, v), h| h[k] = ENV[k] }
    env_vars.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
    yield
  ensure
    original.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
  end
end
