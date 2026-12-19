require "test_helper"

class ChatTest < ActiveSupport::TestCase
  test "suggested_destination extracts the destination from user messages" do
    assert_equal "Oaxaca", chats(:one).suggested_destination
  end

  test "suggested_destination is nil when no user message mentions a destination" do
    assert_nil chats(:two).suggested_destination
  end

  test "suggested_destination uses the known catalog for lowercase messages" do
    chat = chats(:two)
    chat.messages.create!(role: "user", content: "quiero visitar oaxaca")

    assert_equal "Oaxaca", chat.suggested_destination
  end

  test "display_title hides the legacy id suffix" do
    chat = chats(:one)
    chat.update!(title: "Viaje a Oaxaca (12)")

    assert_equal "Viaje a Oaxaca", chat.display_title
  end

  test "ai_pending? is true only for a recent pending request" do
    chat = chats(:one)

    chat.update!(ai_status: "pending", ai_requested_at: Time.current)
    assert chat.ai_pending?

    chat.update!(ai_requested_at: (Chat::AI_PENDING_TIMEOUT + 1.minute).ago)
    refute chat.ai_pending?
  end

  test "a stale pending request is treated as failed" do
    chat = chats(:one)
    chat.update!(ai_status: "pending", ai_requested_at: (Chat::AI_PENDING_TIMEOUT + 1.minute).ago)

    assert chat.ai_pending_stale?
    assert chat.ai_failed?
    assert_equal Chat::STALE_AI_ERROR, chat.ai_error_message
  end

  test "the pending window is longer than the AI response timeout" do
    assert_operator Chat::AI_PENDING_TIMEOUT.to_i, :>, TripAssistant::IA_TIMEOUT_SECONDS
  end

  test "a failed chat exposes its error" do
    chat = chats(:one)
    chat.update!(ai_status: "failed", ai_error: "Error de prueba")

    assert chat.ai_failed?
    assert_equal "Error de prueba", chat.ai_error_message
  end

  test "an idle chat has no AI error" do
    chat = chats(:one)

    assert_equal "idle", chat.ai_status
    refute chat.ai_pending?
    refute chat.ai_failed?
    assert_nil chat.ai_error_message
  end
end
