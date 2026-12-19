require "test_helper"

class ChatChannelTest < ActionCable::Channel::TestCase
  test "subscribes to a stream for the user's own chat" do
    stub_connection current_user: users(:one)

    subscribe id: chats(:one).id

    assert subscription.confirmed?
    assert_has_stream_for chats(:one)
  end

  test "rejects subscription to another user's chat" do
    stub_connection current_user: users(:one)

    subscribe id: chats(:two).id

    assert subscription.rejected?
    assert_no_streams
  end

  test "rejects subscription without an id" do
    stub_connection current_user: users(:one)

    subscribe

    assert subscription.rejected?
    assert_no_streams
  end
end
