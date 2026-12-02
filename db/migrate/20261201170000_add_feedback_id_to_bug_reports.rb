class AddFeedbackIdToBugReports < ActiveRecord::Migration[8.1]
  def change
    add_reference :bug_reports, :feedback, index: true
  end
end
