# frozen_string_literal: true

module Backfills
  # Store the replies from before BugReportReply: ours from each notification and its BCC copy, then
  # the sender's, which the mailbox made a report of its own. Ours go first, as a BCC copy's header
  # names the report it answered, which folding the sender's deletes
  class BugReportRepliesJob < ApplicationJob
    include Sidekiq::IterableJob

    FOLD_PASS = "fold"

    sidekiq_options queue: "low_priority", retry: false

    def build_enumerator(pass = nil, cursor:)
      records = if pass == FOLD_PASS
        # In the order they arrived, so a reply is stored before the email that references it
        BugReport.where(feedback_id: nil).where.not(inbound_email_id: nil)
          .includes(inbound_email: {raw_email_attachment: :blob})
      else
        ActionMailbox::InboundEmail.includes(raw_email_attachment: :blob)
      end
      active_record_records_enumerator(records, cursor:)
    end

    def each_iteration(record, pass = nil)
      (pass == FOLD_PASS) ? fold_into_thread(record) : store_outbound_reply(record)
    end

    # Notifications whose BCC copy never came back, or was incinerated, keep a reply without a body
    def on_complete
      return if arguments.first == FOLD_PASS

      unreplied_notifications.find_each { create_outbound_reply(it) }
      self.class.perform_async(FOLD_PASS)
    end

    private

    # A blob can go missing without its inbound email row - skip rather than stall the backfill
    def mail_for(inbound_email)
      inbound_email&.mail
    rescue ActiveStorage::FileNotFoundError
      nil
    end

    def unreplied_notifications
      Notification.bug_report_reply.where(notifiable_type: "BugReport")
        .where.not(id: BugReportReply.where.not(notification_id: nil).select(:notification_id))
    end

    # The header held the report's id before it held the reply's
    def store_outbound_reply(inbound_email)
      mail = mail_for(inbound_email)
      return if mail.nil? || mail.header[BugReportsMailbox::REPLY_HEADER].blank?

      notification = unreplied_notifications.order(:id).find_by(notifiable_id: mail.header[BugReportsMailbox::REPLY_HEADER].value,
        message_channel_target: EmailNormalizer.normalize(mail.to&.first))
      create_outbound_reply(notification, body: BugReport.body_from_mail(mail), message_id: mail.message_id) if notification.present?
    end

    def create_outbound_reply(notification, body: nil, message_id: nil)
      BugReportReply.create!(bug_report_id: notification.notifiable_id, kind: :outbound, notification:, body:, message_id:,
        email: notification.message_channel_target, created_at: notification.created_at)
    end

    def fold_into_thread(bug_report)
      mail = mail_for(bug_report.inbound_email)
      return if mail.nil?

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
