class BugReportsMailbox < ApplicationMailbox
  # On our replies to a report, whose BCC to the inbox is forwarded back here. Holds the reply's id
  REPLY_HEADER = "X-Bike-Index-Bug-Report-Reply"
  # On feedback notifications - a reply or forward quotes the feedback link, but drops the header
  FEEDBACK_HEADER = "X-Bike-Index-Feedback-Id"

  def process
    return record_outbound_message_id if mail.header[REPLY_HEADER].present?

    email, from_name = BugReport.sender_from_mail(mail)
    feedback_id = mail[FEEDBACK_HEADER]&.value.presence&.to_i if BugReport.our_address?(mail.from&.first)
    threaded_bug_report = BugReport.for_message_ids(BugReport.referenced_message_ids(mail)) unless feedback_id
    record = if threaded_bug_report
      threaded_bug_report.update!(status: :unprioritized) if threaded_bug_report.resolved?
      threaded_bug_report.replies.create!(kind: :inbound, email:, from_name:, body: BugReport.body_from_mail(mail),
        message_id: mail.message_id, inbound_email:)
    else
      bug_report_from_mail(email:, from_name:, feedback_id:)
    end
    attach_images(record)
  end

  private

  def bug_report_from_mail(email:, from_name:, feedback_id:)
    # The feedback created its report already, with the feedback's text rather than the email's
    bug_report = feedback_id && BugReport.find_by(feedback_id:) ||
      BugReport.new(feedback_id:, email:, from_name:, received_at: mail.date || Time.current)
    bug_report.update!(inbound_email:, message_id: mail.message_id, receiver: BugReport.receiver_from_mail(mail),
      subject: mail.subject, body: BugReport.body_from_mail(mail))
    bug_report
  end

  # The copy as Postmark delivered it, so its Message-ID is the one the sender's reply references
  def record_outbound_message_id
    BugReportReply.outbound.find_by(id: mail.header[REPLY_HEADER].value, message_id: nil,
      email: EmailNormalizer.normalize(mail.to&.first))&.update(message_id: mail.message_id)
  end

  def attach_images(record)
    mail.attachments.each do |attachment|
      next unless attachment.mime_type&.start_with?("image/")

      record.images.attach(
        io: StringIO.new(attachment.decoded),
        filename: attachment.filename,
        content_type: attachment.mime_type
      )
    end
  end
end
