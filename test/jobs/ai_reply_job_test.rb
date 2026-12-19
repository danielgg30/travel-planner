require "test_helper"
require "turbo/broadcastable/test_helper"

class AiReplyJobTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include Turbo::Broadcastable::TestHelper
  include ActionCable::TestHelper

  setup do
    @chat = chats(:one)
  end

  test "perform_later enqueues the job with chat and message ids" do
    user_message = @chat.messages.create!(role: "user", content: "Prueba de encolamiento")

    assert_enqueued_with(job: AiReplyJob, args: [ @chat.id, user_message.id ]) do
      AiReplyJob.perform_later(@chat.id, user_message.id)
    end
  end

  test "perform creates the assistant message and marks the chat idle" do
    user_message = @chat.messages.create!(role: "user", content: "Prueba con IA disponible")
    assistant = Object.new
    assistant.define_singleton_method(:reply) { "Opción 1: Oaxaca (aprox. $750 MXN)\nDía 1: Centro histórico." }
    broadcasts = nil

    assert_difference -> { @chat.messages.where(role: "assistant").count }, 1 do
      broadcasts = capture_turbo_stream_broadcasts(@chat) do
        with_assistant(assistant) do
          AiReplyJob.perform_now(@chat.id, user_message.id)
        end
      end
    end

    assistant_message = @chat.messages.where(role: "assistant").last
    assert_equal %w[update update replace], broadcasts.map { |broadcast| broadcast["action"] }
    assert_includes broadcasts.first.text, "La IA está pensando en tu viaje"
    assert_includes broadcasts.last.text, "Opción 1: Oaxaca"
    assert_equal "message_#{assistant_message.id}", broadcasts.last["target"]
    assert_equal "idle", @chat.reload.ai_status
    assert_nil @chat.ai_error
    assert_equal "Opción 1: Oaxaca (aprox. $750 MXN)\nDía 1: Centro histórico.",
                 assistant_message.content
  end

  test "perform streams chunks over ChatChannel and saves the full response" do
    user_message = @chat.messages.create!(role: "user", content: "Streaming a Oaxaca")
    chat = @chat
    placeholder_during_streaming = nil
    streaming_assistant = Object.new
    streaming_assistant.define_singleton_method(:reply) do |&block|
      placeholder_during_streaming = chat.messages.where(role: "assistant").last
      [ "Opción 1: ", "Oaxaca", "\nDía 1: Centro." ].each { |fragment| block.call(fragment) }
      "Opción 1: Oaxaca\nDía 1: Centro."
    end
    chunks = nil
    broadcasts = nil

    broadcasts = capture_turbo_stream_broadcasts(@chat) do
      chunks = capture_broadcasts(ChatChannel.broadcasting_for(@chat)) do
        with_assistant(streaming_assistant) do
          AiReplyJob.perform_now(@chat.id, user_message.id)
        end
      end
    end

    assistant_message = @chat.messages.where(role: "assistant").last
    assert_equal "", placeholder_during_streaming.content
    assert_equal assistant_message.id, placeholder_during_streaming.id
    assert_equal "Opción 1: Oaxaca\nDía 1: Centro.", assistant_message.content
    assert_equal 3, chunks.size
    assert_equal [ "Opción 1: ", "Oaxaca", "\nDía 1: Centro." ], chunks.map { |chunk| chunk["fragment"] }
    assert_equal [ assistant_message.id ] * 3, chunks.map { |chunk| chunk["message_id"] }
    assert_equal [ @chat.id ] * 3, chunks.map { |chunk| chunk["chat_id"] }
    assert_equal [ "chat_chunk" ] * 3, chunks.map { |chunk| chunk["type"] }
    assert_equal %w[update update replace], broadcasts.map { |broadcast| broadcast["action"] }
    assert_equal "idle", @chat.reload.ai_status
  end

  test "perform persists the failure and broadcasts an error" do
    user_message = @chat.messages.create!(role: "user", content: "Prueba sin IA disponible")
    chat = @chat
    placeholder_id = nil
    failing_assistant = Object.new
    failing_assistant.define_singleton_method(:reply) do
      placeholder_id = chat.messages.where(role: "assistant").last.id
      raise TripAssistant::Error, "servicio no disponible"
    end
    broadcasts = nil

    assert_no_difference -> { @chat.messages.where(role: "assistant").count } do
      broadcasts = capture_turbo_stream_broadcasts(@chat) do
        with_assistant(failing_assistant) do
          AiReplyJob.perform_now(@chat.id, user_message.id)
        end
      end
    end

    assert_equal 3, broadcasts.size
    assert_equal %w[update remove update], broadcasts.map { |broadcast| broadcast["action"] }
    assert_equal "message_#{placeholder_id}", broadcasts[1]["target"]
    assert_includes broadcasts.first.text, "La IA está pensando en tu viaje"
    assert_includes broadcasts.last.text, "No se pudo generar la respuesta de la IA"
    assert_equal "failed", @chat.reload.ai_status
    assert_includes @chat.ai_error, "servicio no disponible"
  end

  test "perform cleans up the placeholder if streaming fails mid-response" do
    user_message = @chat.messages.create!(role: "user", content: "Fallo a mitad del streaming")
    failing_assistant = Object.new
    failing_assistant.define_singleton_method(:reply) do |&block|
      block.call("Opción 1: parcial")
      raise TripAssistant::Error, "conexión interrumpida"
    end
    broadcasts = nil

    assert_no_difference -> { @chat.messages.where(role: "assistant").count } do
      broadcasts = capture_turbo_stream_broadcasts(@chat) do
        with_assistant(failing_assistant) do
          AiReplyJob.perform_now(@chat.id, user_message.id)
        end
      end
    end

    assert_equal %w[update remove update], broadcasts.map { |broadcast| broadcast["action"] }
    assert_equal "failed", @chat.reload.ai_status
    assert_includes @chat.ai_error, "conexión interrumpida"
  end

  test "perform does not respond if the user message is no longer the last" do
    first_message = @chat.messages.create!(role: "user", content: "Primer mensaje")
    @chat.messages.create!(role: "user", content: "Segundo mensaje")

    assert_no_difference -> { @chat.messages.where(role: "assistant").count } do
      assert_no_turbo_stream_broadcasts @chat do
        AiReplyJob.perform_now(@chat.id, first_message.id)
      end
    end

    assert_equal "idle", @chat.reload.ai_status
  end

  private

  # Minitest 6 ya no incluye minitest/mock, así que reemplazamos TripAssistant.new
  # durante el bloque y restauramos el original al terminar.
  def with_assistant(assistant)
    original_new = TripAssistant.method(:new)
    TripAssistant.define_singleton_method(:new) { |*_args| assistant }

    yield
  ensure
    TripAssistant.define_singleton_method(:new, original_new)
  end
end
