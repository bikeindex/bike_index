# frozen_string_literal: true

module Backfills
  # Store the replies from before BugReportReply: ours from each notification and its BCC copy, and
  # the sender's, which the mailbox made a report of its own. Walks the inbound emails Action Mailbox
  # still holds in the order they arrived, so a reply is stored before the email that references it
  class BugReportRepliesJob < ApplicationJob
    include Sidekiq::IterableJob

    sidekiq_options queue: "low_priority", retry: false

    def build_enumerator(cursor:)
      active_record_records_enumerator(ActionMailbox::InboundEmail.includes(raw_email_attachment: :blob), cursor:)
    end

    def each_iteration(inbound_email)
      mail = mail_for(inbound_email)
      return if mail.nil?

      if mail.header[BugReportsMailbox::REPLY_HEADER].present?
        store_outbound_reply(mail)
      else
        bug_report = BugReport.find_by(inbound_email_id: inbound_email.id, feedback_id: nil)
        fold_into_thread(bug_report, mail) if bug_report.present?
      end
    end

    # Notifications whose BCC copy never came back, or was incinerated, keep a reply without a body
    def on_complete
      unreplied_notifications.find_each { create_outbound_reply(it) }
    end

    private

    # A blob can go missing without its inbound email row - skip rather than stall the backfill
    def mail_for(inbound_email)
      inbound_email.mail
    rescue ActiveStorage::FileNotFoundError
      nil
    end

    def unreplied_notifications
      Notification.bug_report_reply.where(notifiable_type: "BugReport")
        .where.not(id: BugReportReply.where.not(notification_id: nil).select(:notification_id))
    end

    # The header held the report's id before it held the reply's
    def store_outbound_reply(mail)
      notification = unreplied_notifications.order(:id).find_by(notifiable_id: mail.header[BugReportsMailbox::REPLY_HEADER].value,
        message_channel_target: EmailNormalizer.normalize(mail.to&.first))
      create_outbound_reply(notification, body: BugReport.body_from_mail(mail), message_id: mail.message_id) if notification.present?
    end

    def create_outbound_reply(notification, body: nil, message_id: nil)
      BugReportReply.create!(bug_report_id: notification.notifiable_id, kind: :outbound, notification:, body:, message_id:,
        email: notification.message_channel_target, created_at: notification.created_at)
    end

    def fold_into_thread(bug_report, mail)
      thread = BugReport.for_message_ids(BugReport.referenced_message_ids(mail))
      return if thread.blank? || thread.id >= bug_report.id

      reply = thread.replies.create!(kind: :inbound, email: bug_report.email, from_name: bug_report.from_name,
        body: bug_report.body, message_id: bug_report.message_id, inbound_email_id: bug_report.inbound_email_id,
        created_at: bug_report.received_at || bug_report.created_at)
      bug_report.images_attachments.each { it.update!(record: reply) }
      bug_report.replies.each { it.update!(bug_report: thread) }
      bug_report.reply_notifications.each { it.update!(notifiable: thread) }
      BugReport.find(bug_report.id).destroy!
    end
  end
end
