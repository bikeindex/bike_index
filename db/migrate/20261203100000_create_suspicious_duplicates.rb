class CreateSuspiciousDuplicates < ActiveRecord::Migration[8.1]
  def change
    create_table :suspicious_duplicates do |t|
      t.references :bike, index: false
      t.references :stolen_bike, index: true
      t.references :user, index: true
      t.references :confirmer, index: false
      t.jsonb :evidence
      t.timestamps
    end
    add_index :suspicious_duplicates, %i[bike_id stolen_bike_id], unique: true
  end
end
