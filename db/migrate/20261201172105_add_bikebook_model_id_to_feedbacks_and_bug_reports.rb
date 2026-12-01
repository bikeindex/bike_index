class AddBikebookModelIdToFeedbacksAndBugReports < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :feedbacks, :bikebook_model, index: {algorithm: :concurrently}
    add_reference :bug_reports, :bikebook_model, index: {algorithm: :concurrently}
  end
end
