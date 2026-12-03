require "rails_helper"

RSpec.describe Backfills::BugReportFeedbackIdJob, type: :job do
  let(:instance) { described_class.new }

  describe "perform" do
    let(:user) { FactoryBot.create(:user_confirmed) }
    let(:feedback) { FactoryBot.create(:feedback, user:, name: "Feedback Name") }
    let(:body) { %(<a href="https://bikeindex.org/admin/feedbacks/#{feedback.id}">read full message</a>) }
    let!(:bug_report) { FactoryBot.create(:bug_report, body:, email: "contact@bikeindex.org", tags: %w[feedback]) }
    let!(:bug_report_untagged) { FactoryBot.create(:bug_report, body:) }
    let!(:bug_report_deleted_feedback) do
      FactoryBot.create(:bug_report, body: %(<a href="https://bikeindex.org/admin/feedbacks/126340">read</a>),
        email: "sender@example.com", tags: %w[feedback])
    end

    it "sets the feedback_id from the link on feedback notifications, and the sender from the feedback" do
      feedback.bug_report.destroy
      instance.perform

      expect(bug_report.reload).to have_attributes(feedback_id: feedback.id, email: feedback.email,
        from_name: "Feedback Name", user_id: user.id)
      expect(bug_report_untagged.reload.feedback_id).to be_nil
      expect(bug_report_deleted_feedback.reload).to have_attributes(feedback_id: 126340, email: "sender@example.com")
    end
  end
end
