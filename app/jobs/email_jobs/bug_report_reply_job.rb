# frozen_string_literal: true

module EmailJobs
  class BugReportReplyJob < ApplicationJob
    sidekiq_options queue: "notify", retry: 3

    def perform(bug_report_reply_id)
      bug_report_reply = BugReportReply.find_by(id: bug_report_reply_id)
      return if bug_report_reply&.notification.blank?

      Notifications::Deliver.track_email(bug_report_reply.notification) do
        CustomerMailer.bug_report_reply(bug_report_reply).deliver_now
      end
    end
  end
end
