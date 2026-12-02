class BugReportsMailbox < ApplicationMailbox
  # On our replies to a report, whose BCC to the inbox is forwarded back here
  REPLY_HEADER = "X-Bike-Index-Bug-Report-Reply"

  def process
    return if mail.header[REPLY_HEADER].present?

    body = body_text
    feedback_id = BugReport.feedback_id_from_mail(mail, body)
    mail_attributes = {inbound_email:, message_id: mail.message_id, receiver: BugReport.receiver_from_mail(mail)}
    # The feedback created its report already
    feedback_bug_report = feedback_id && BugReport.find_by(feedback_id:)
    return feedback_bug_report.update!(mail_attributes) if feedback_bug_report

    email, from_name = BugReport.sender_from_mail(mail)
    bug_report = BugReport.create!(
      **mail_attributes,
      feedback_id:,
      email:,
      from_name:,
      subject: mail.subject,
      body:,
      received_at: mail.date || Time.current
    )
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
