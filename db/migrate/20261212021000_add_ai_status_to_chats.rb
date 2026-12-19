class AddAiStatusToChats < ActiveRecord::Migration[8.1]
  def change
    add_column :chats, :ai_status, :string, null: false, default: "idle"
    add_column :chats, :ai_error, :text
    add_column :chats, :ai_requested_at, :datetime
  end
end
