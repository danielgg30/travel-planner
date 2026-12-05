class CreateTrips < ActiveRecord::Migration[8.1]
  def change
    create_table :trips do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title
      t.string :destination
      t.text :itinerary
      t.decimal :estimated_cost

      t.timestamps
    end
  end
end
