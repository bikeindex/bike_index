# frozen_string_literal: true

module Backfills
  class BugReportFeedbackIdJob < ApplicationJob
    sidekiq_options queue: "low_priority", retry: false

    def perform
      BugReport.with_tag(BugReport::FEEDBACK_TAG).where(feedback_id: nil).find_each do |bug_report|
        bug_report.update(feedback_id: BugReport.feedback_id_from_body(bug_report.body))
      end
    end
  end
end
