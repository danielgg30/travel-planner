class AddChatIdToTrips < ActiveRecord::Migration[8.1]
  def change
    add_reference :trips, :chat, null: true, foreign_key: true
    add_index :trips, :chat_id, if_not_exists: true
  end
end
