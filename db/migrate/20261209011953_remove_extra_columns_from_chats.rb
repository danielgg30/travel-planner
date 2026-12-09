class RemoveExtraColumnsFromChats < ActiveRecord::Migration[8.1]
  def change
    remove_column :chats, :destination, :string
    remove_column :chats, :budget, :decimal
    remove_column :chats, :days, :integer
    remove_column :chats, :interests, :string
  end
end
