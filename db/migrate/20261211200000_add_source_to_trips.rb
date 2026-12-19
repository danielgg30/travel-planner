class AddSourceToTrips < ActiveRecord::Migration[8.1]
  def change
    add_reference :trips, :source_message, foreign_key: { to_table: :messages }, index: true
    add_column :trips, :source_option_index, :integer
    add_index :trips, [ :user_id, :source_message_id, :source_option_index ],
              unique: true, name: "index_trips_on_user_and_source_option"
  end
end
