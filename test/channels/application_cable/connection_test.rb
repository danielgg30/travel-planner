require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  WardenStub = Struct.new(:user)

  test "connects with an authenticated user" do
    connect env: { "warden" => WardenStub.new(users(:one)) }

    assert_equal users(:one), connection.current_user
  end

  test "rejects the connection without an authenticated user" do
    assert_reject_connection do
      connect env: { "warden" => WardenStub.new(nil) }
    end
  end
end
