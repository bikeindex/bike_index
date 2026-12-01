class CreateUserEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :user_events do |t|
      t.integer :kind
      t.bigint :user_id
      t.bigint :organization_id
      t.bigint :bike_id

      t.timestamps
    end
    add_index :user_events, :user_id
    add_index :user_events, :organization_id
    add_index :user_events, :bike_id
    add_index :user_events, :created_at
  end
end
