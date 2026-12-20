class AddMergeRecordToPosRegistrationMatches < ActiveRecord::Migration[8.1]
  def change
    add_column :pos_registration_matches, :merge_record, :jsonb
  end
end
