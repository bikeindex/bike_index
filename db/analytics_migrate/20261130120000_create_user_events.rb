class CreateUserEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :user_events do |t|
      t.integer :kind
      t.references :user
      t.references :organization
      t.references :bike

      t.timestamps
    end
    add_index :user_events, :created_at
  end
end
