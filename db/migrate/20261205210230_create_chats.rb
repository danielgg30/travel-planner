class CreateChats < ActiveRecord::Migration[8.1]
  def change
    create_table :chats do |t|
      t.references :user, null: false, foreign_key: true
      t.string :destination
      t.decimal :budget
      t.integer :days
      t.text :interests

      t.timestamps
    end
  end
end
