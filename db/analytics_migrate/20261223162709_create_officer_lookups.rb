class CreateOfficerLookups < ActiveRecord::Migration[8.1]
  def change
    create_table :officer_lookups do |t|
      t.uuid :uuid, null: false
      t.references :organization
      t.references :user
      t.integer :entry_method
      t.string :bikebook_model_id
      t.string :search_text
      t.string :qr_host
      t.string :manufacturer_class
      t.jsonb :answers
      t.string :result_class
      t.boolean :mismatch, default: false, null: false
      t.string :mismatch_reasons, array: true, default: [], null: false
      t.boolean :no_label, default: false, null: false
      t.string :region
      t.string :city
      t.boolean :serial_checked, default: false, null: false
      t.boolean :stolen_match, default: false, null: false
      t.boolean :sent_to_bikebook, default: false, null: false

      t.timestamps
    end
    add_index :officer_lookups, :uuid, unique: true
    add_index :officer_lookups, :created_at
    add_index :officer_lookups, :bikebook_model_id
  end
end
