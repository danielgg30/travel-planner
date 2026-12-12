require "test_helper"
require "turbo/broadcastable/test_helper"

class AiReplyJobTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include Turbo::Broadcastable::TestHelper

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

    assert_equal %w[update update append], broadcasts.map { |broadcast| broadcast["action"] }
    assert_includes broadcasts.first.text, "La IA está pensando en tu viaje"
    assert_includes broadcasts.last.text, "Opción 1: Oaxaca"
    assert_equal "idle", @chat.reload.ai_status
    assert_nil @chat.ai_error
    assert_equal "Opción 1: Oaxaca (aprox. $750 MXN)\nDía 1: Centro histórico.",
                 @chat.messages.where(role: "assistant").last.content
  end

  test "perform persists the failure and broadcasts an error" do
    user_message = @chat.messages.create!(role: "user", content: "Prueba sin IA disponible")
    failing_assistant = Object.new
    failing_assistant.define_singleton_method(:reply) { raise TripAssistant::Error, "servicio no disponible" }
    broadcasts = nil

    assert_no_difference -> { @chat.messages.where(role: "assistant").count } do
      broadcasts = capture_turbo_stream_broadcasts(@chat) do
        with_assistant(failing_assistant) do
          AiReplyJob.perform_now(@chat.id, user_message.id)
        end
      end
    end

    assert_equal 2, broadcasts.size
    assert_equal %w[update update], broadcasts.map { |broadcast| broadcast["action"] }
    assert_includes broadcasts.first.text, "La IA está pensando en tu viaje"
    assert_includes broadcasts.last.text, "No se pudo generar la respuesta de la IA"
    assert_equal "failed", @chat.reload.ai_status
    assert_includes @chat.ai_error, "servicio no disponible"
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
