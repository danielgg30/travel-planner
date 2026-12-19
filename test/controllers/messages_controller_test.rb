require "test_helper"

class MessagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  setup do
    @user = users(:one)
    sign_in @user
    @chat = chats(:one)
  end

  test "should create message and mark the chat as pending" do
    assert_difference "Message.where(role: 'user').count", 1 do
      post chat_messages_path(@chat), params: { message: { content: "Pide más días en Oaxaca" } }
    end
    assert_redirected_to chat_path(@chat)
    assert_equal "pending", @chat.reload.ai_status
    assert_not_nil @chat.ai_requested_at
    assert_enqueued_with(job: AiReplyJob, args: [ @chat.id, @chat.messages.last.id ])
  end

  test "should not create a message while the IA is pending" do
    @chat.update!(ai_status: "pending", ai_requested_at: Time.current)

    assert_no_difference "Message.count" do
      post chat_messages_path(@chat), params: { message: { content: "Otro mensaje" } }
    end

    assert_redirected_to chat_path(@chat)
    assert_equal "La IA todavía está generando la respuesta. Espera un momento.", flash[:alert]
  end

  test "should allow a new message when a pending response is stale" do
    @chat.update!(ai_status: "pending", ai_requested_at: (Chat::AI_PENDING_TIMEOUT + 1.minute).ago)

    assert_difference "Message.where(role: 'user').count", 1 do
      post chat_messages_path(@chat), params: { message: { content: "Intento de nuevo" } }
    end

    assert_equal "pending", @chat.reload.ai_status
  end

  test "should not create empty message" do
    assert_no_difference "Message.count" do
      post chat_messages_path(@chat), params: { message: { content: "" } }
    end
    assert_redirected_to chat_path(@chat)
    assert_equal "Escribe un mensaje.", flash[:alert]
  end

  test "should not create message in other user's chat" do
    other_chat = chats(:two)
    post chat_messages_path(other_chat), params: { message: { content: "Hola" } }
    assert_response :not_found
  end
end
