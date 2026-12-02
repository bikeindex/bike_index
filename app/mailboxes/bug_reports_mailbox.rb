class BugReportsMailbox < ApplicationMailbox
  # On our replies to a report, whose BCC to the inbox is forwarded back here
  REPLY_HEADER = "X-Bike-Index-Bug-Report-Reply"

  def process
    return if mail.header[REPLY_HEADER].present?

    email, from_name = BugReport.sender_from_mail(mail)
    body = body_text
    tags = BugReport.tags_from_mail(mail, body)
    bug_report = BugReport.create!(
      inbound_email:,
      message_id: mail.message_id,
      email:,
      from_name:,
      receiver: BugReport.receiver_from_mail(mail),
      subject: mail.subject,
      body:,
      tags:,
      bikebook_model_id: (feedback_bikebook_model_id(body) if tags.include?(BugReport::FEEDBACK_TAG)),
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

  def feedback_bikebook_model_id(body)
    Feedback.where(id: body[BugReport::FEEDBACK_LINK_REGEX, 1]).pick(:bikebook_model_id)
  end

  def body_text
    part = mail.multipart? ? (mail.text_part || mail.html_part) : mail
    part&.decoded
  end
end
