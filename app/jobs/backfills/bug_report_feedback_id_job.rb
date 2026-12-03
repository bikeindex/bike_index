# frozen_string_literal: true

module Backfills
  # Feedback notifications were tagged rather than linked to their feedback
  class BugReportFeedbackIdJob < ApplicationJob
    sidekiq_options queue: "low_priority", retry: false

    LEGACY_TAG = "feedback"

    def perform
      BugReport.where(feedback_id: nil).where("body LIKE ?", "%/admin/feedbacks/%").find_each do |bug_report|
        next unless bug_report.tags.include?(LEGACY_TAG) || feedback_notification?(bug_report)

        bug_report.update(feedback_id: BugReport.feedback_id_from_body(bug_report.body))
      end
      BugReport.with_tag(LEGACY_TAG).find_each { it.update(tags: it.tags - [LEGACY_TAG]) }
    end

    private

    # Most inbound emails have been incinerated, so the headers are gone. The notification's
    # subject and Reply-To are the feedback's own, which a reply or forward's aren't
    def feedback_notification?(bug_report)
      feedback = Feedback.find_by(id: BugReport.feedback_id_from_body(bug_report.body))
      feedback&.title == bug_report.subject &&
        EmailNormalizer.normalize(feedback.email) == bug_report.email
    end
  end
end
