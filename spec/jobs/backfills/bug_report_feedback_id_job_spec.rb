require "rails_helper"

RSpec.describe Backfills::BugReportFeedbackIdJob, type: :job do
  let(:instance) { described_class.new }

  describe "perform" do
    let(:user) { FactoryBot.create(:user_confirmed) }
    let(:feedback) { FactoryBot.create(:feedback, user:, name: "Feedback Name", title: "Found Bike") }
    let(:body) { %(<a href="https://bikeindex.org/admin/feedbacks/#{feedback.id}">read full message</a>) }
    let!(:bug_report) do
      FactoryBot.create(:bug_report, body:, email: "contact@bikeindex.org", tags: %w[feedback parking])
    end
    let!(:bug_report_untagged) { FactoryBot.create(:bug_report, body:, email: feedback.email, subject: "Found Bike") }
    let!(:bug_report_reply) { FactoryBot.create(:bug_report, body:, email: "staff@bikeindex.org", subject: "Re: Found Bike") }
    let!(:bug_report_deleted_feedback) do
      FactoryBot.create(:bug_report, body: %(<a href="https://bikeindex.org/admin/feedbacks/126340">read</a>),
        email: "sender@example.com", tags: %w[feedback])
    end

    it "links feedback notifications to their feedback, taking the sender from it, and drops the feedback tag" do
      feedback.bug_report.destroy
      instance.perform

      expect(bug_report.reload).to have_attributes(feedback_id: feedback.id, email: feedback.email,
        from_name: "Feedback Name", user_id: user.id, tags: %w[parking])
      expect(bug_report_untagged.reload).to have_attributes(feedback_id: feedback.id, user_id: user.id)
      expect(bug_report_reply.reload.feedback_id).to be_nil
      expect(bug_report_deleted_feedback.reload).to have_attributes(feedback_id: 126340, email: "sender@example.com", tags: [])
    end
  end
end
