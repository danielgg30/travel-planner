class AddPaginationIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :chats, [ :user_id, :updated_at ]
    add_index :trips, [ :user_id, :created_at ]
  end
end
