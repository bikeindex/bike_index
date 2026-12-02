require "rails_helper"

RSpec.describe Backfills::BugReportFeedbackIdJob, type: :job do
  let(:instance) { described_class.new }

  describe "perform" do
    let(:body) { %(<a href="https://bikeindex.org/admin/feedbacks/126340">read full message</a>) }
    let!(:bug_report) { FactoryBot.create(:bug_report, body:, tags: %w[feedback]) }
    let!(:bug_report_untagged) { FactoryBot.create(:bug_report, body:) }

    it "sets the feedback_id from the link on feedback notifications" do
      instance.perform

      expect(bug_report.reload.feedback_id).to eq 126340
      expect(bug_report_untagged.reload.feedback_id).to be_nil
    end
  end
end
