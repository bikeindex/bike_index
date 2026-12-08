class CreateBugReportReplies < ActiveRecord::Migration[8.1]
  def change
    create_table :bug_report_replies do |t|
      t.references :bug_report, null: false, foreign_key: true
      t.integer :kind, default: 0, null: false
      t.text :email
      t.text :from_name
      t.text :body
      t.text :message_id, index: true
      t.references :notification
      t.references :inbound_email, foreign_key: {to_table: :action_mailbox_inbound_emails, on_delete: :nullify}

      t.timestamps
    end
    add_index :bug_reports, :message_id
  end
end
