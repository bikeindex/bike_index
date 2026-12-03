class BugReportsMailbox < ApplicationMailbox
  # On our replies to a report, whose BCC to the inbox is forwarded back here
  REPLY_HEADER = "X-Bike-Index-Bug-Report-Reply"
  # On feedback notifications - a reply or forward quotes the feedback link, but drops the header
  FEEDBACK_HEADER = "X-Bike-Index-Feedback-Id"

  def process
    return if mail.header[REPLY_HEADER].present?

    body = body_text
    email, from_name = BugReport.sender_from_mail(mail)
    feedback_id = mail[FEEDBACK_HEADER]&.value.presence&.to_i if BugReport.our_address?(mail.from&.first)
    # The feedback created its report already, with the feedback's text rather than the email's
    bug_report = feedback_id && BugReport.find_by(feedback_id:) ||
      BugReport.new(feedback_id:, email:, from_name:, received_at: mail.date || Time.current)
    bug_report.update!(inbound_email:, message_id: mail.message_id, receiver: BugReport.receiver_from_mail(mail),
      subject: mail.subject, body:)
    mail.attachments.each do |attachment|
      next unless attachment.mime_type&.start_with?("image/")

      bug_report.images.attach(
        io: StringIO.new(attachment.decoded),
        filename: attachment.filename,
        content_type: attachment.mime_type
      )
    end
  end

  private

  def body_text
    part = mail.multipart? ? (mail.text_part || mail.html_part) : mail
    part&.decoded
  end
end
