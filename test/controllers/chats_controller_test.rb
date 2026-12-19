require "test_helper"

class ChatsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  setup do
    @user = users(:one)
    sign_in @user
  end

  test "should get index with own chats only" do
    get chats_path
    assert_response :success
    assert_select "h1", "Mis conversaciones"
    assert_select "a", text: chats(:one).title
    assert_select "a", text: "Mi cuenta"
    assert_no_match(/Segundo chat de pruebas/, response.body)
  end

  test "paginates conversations" do
    11.times { |i| @user.chats.create!(title: "Conversación extra #{i}") }

    get chats_path
    assert_response :success
    assert_select ".chat-card", count: 10
    assert_select ".pagination-info", text: /Página 1 de 2/
    assert_select "a[rel='next']"

    get chats_path(page: 2)
    assert_response :success
    assert_select ".chat-card", count: 2
    assert_select ".pagination-info", text: /Página 2 de 2/
    assert_select "a[rel='prev']"
  end

  test "clamps an out-of-range page" do
    11.times { |i| @user.chats.create!(title: "Conversación extra #{i}") }

    get chats_path(page: 99)

    assert_response :success
    assert_select ".pagination-info", text: /Página 2 de 2/
  end

  test "should show the AI status in the chat list" do
    chat = chats(:one)
    chat.update!(ai_status: "failed", ai_error: "Error de prueba")

    get chats_path

    assert_response :success
    assert_select ".tag-error", text: "No se pudo responder"
  end


  test "should prefill the prompt from a category" do
    get new_chat_path(prompt: "5 días en Oaxaca con $16,000 MXN")

    assert_response :success
    assert_match(/5 días en Oaxaca con \$16,000 MXN/, response.body)
  end

  test "should get new" do
    get new_chat_path
    assert_response :success
    assert_select ".prompt-chip", count: 3
    assert_select "button[data-message-suggestion-param]", minimum: 3
  end

  test "should create chat with valid content" do
    assert_difference "Chat.count", 1 do
      assert_difference "Message.count", 1 do
        post chats_path, params: { message: { content: "Viaje a Oaxaca, 5 días, presupuesto $5000 MXN" } }
      end
    end
    assert_redirected_to chat_path(Chat.last)
    assert_equal "Viaje a Oaxaca", Chat.last.title
    assert_equal "pending", Chat.last.ai_status
    assert_not_nil Chat.last.ai_requested_at
    assert_enqueued_with(job: AiReplyJob, args: [ Chat.last.id, Chat.last.messages.last.id ])
    follow_redirect!
    assert_response :success
    assert_select "h1", Chat.last.title
    assert_select ".ai-pending", text: /La IA está pensando/
  end

  test "should not create chat with empty content" do
    assert_no_difference "Chat.count" do
      post chats_path, params: { message: { content: "" } }
    end
    assert_redirected_to new_chat_path
    assert_equal "Cuéntanos qué viaje quieres planear.", flash[:alert]
  end

  test "should show own chat" do
    chat = chats(:one)
    get chat_path(chat)
    assert_response :success
    assert_select "h1", chat.title
    assert_select "#ai_status_chat_#{chat.id}"
  end

  test "should show a pending indicator" do
    chat = chats(:one)
    chat.update!(ai_status: "pending", ai_requested_at: Time.current)

    get chat_path(chat)

    assert_response :success
    assert_select ".ai-pending", text: /La IA está pensando en tu viaje/
    assert_select "button", text: "Reintentar", count: 0
  end

  test "should show the failure and a retry button" do
    chat = chats(:one)
    chat.update!(ai_status: "failed", ai_error: "No se pudo generar la respuesta.")

    get chat_path(chat)

    assert_response :success
    assert_select ".flash-alert", text: /No se pudo generar la respuesta/
    assert_select "button", text: "Reintentar"
  end

  test "should show retry for a stale pending response" do
    chat = chats(:one)
    chat.update!(ai_status: "pending", ai_requested_at: (Chat::AI_PENDING_TIMEOUT + 1.minute).ago)

    get chat_path(chat)

    assert_response :success
    assert_select "button", text: "Reintentar"
  end

  test "should show option cards for assistant messages" do
    get chat_path(chats(:one))
    assert_response :success
    assert_select ".option-card", minimum: 5
    assert_select "a", { text: "Guardar esta opción", count: 5 }
  end

  test "should mark saved options in the chat" do
    trip = trips(:one)
    trip.update!(source_message: messages(:two), source_option_index: 0)

    get chat_path(chats(:one))
    assert_response :success
    assert_select "a", { text: "Ver viaje guardado", count: 1 }
    assert_select "a", { text: "Guardar esta opción", count: 4 }
  end

  test "should retry the last user message after a failure" do
    chat = chats(:one)
    chat.update!(ai_status: "failed", ai_error: "Error de prueba")
    message = chat.messages.create!(role: "user", content: "Intento nuevo")

    assert_enqueued_with(job: AiReplyJob, args: [ chat.id, message.id ]) do
      post retry_ai_chat_path(chat)
    end

    assert_redirected_to chat_path(chat)
    assert_equal "Reintentando respuesta...", flash[:notice]
    assert_equal "pending", chat.reload.ai_status
    assert_nil chat.ai_error
  end

  test "should not retry while the IA is pending" do
    chat = chats(:one)
    chat.update!(ai_status: "pending", ai_requested_at: Time.current)
    chat.messages.create!(role: "user", content: "Intento nuevo")

    assert_no_enqueued_jobs do
      post retry_ai_chat_path(chat)
    end

    assert_redirected_to chat_path(chat)
    assert_equal "La IA todavía está generando la respuesta.", flash[:alert]
  end

  test "should not retry when the last message is from the assistant" do
    chat = chats(:one)
    chat.update!(ai_status: "failed", ai_error: "Error de prueba")
    chat.messages.create!(role: "assistant", content: "Respuesta final")

    assert_no_enqueued_jobs do
      post retry_ai_chat_path(chat)
    end

    assert_redirected_to chat_path(chat)
    assert_equal "No hay una respuesta pendiente para reintentar.", flash[:alert]
  end

  test "should not retry another user's chat" do
    post retry_ai_chat_path(chats(:two))
    assert_response :not_found
  end

  test "should not show other user's chat" do
    get chat_path(chats(:two))
    assert_response :not_found
  end

  test "should destroy own chat" do
    assert_difference "Chat.count", -1 do
      delete chat_path(chats(:one))
    end
    assert_redirected_to chats_path
    assert_equal "Conversación eliminada.", flash[:notice]
  end

  test "should keep saved trips when destroying the chat" do
    trip = trips(:one)
    trip.update!(source_message: messages(:two), source_option_index: 0)

    delete chat_path(chats(:one))

    assert Trip.exists?(trip.id)
    assert_nil trip.reload.source_message_id
  end

  test "should not destroy other user's chat" do
    chat = chats(:two)
    delete chat_path(chat)
    assert_response :not_found
    assert Chat.exists?(chat.id)
  end
end
