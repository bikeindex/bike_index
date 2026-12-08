require "rails_helper"

RSpec.describe EmailJobs::BugReportReplyJob, type: :job do
  include ActionMailbox::TestHelper

  let(:inbound_email) do
    receive_inbound_email_from_mail(from: "reporter@example.com", to: "support@bikeindex.org",
      subject: "Search is broken", body: "Nothing happened")
  end
  let(:bug_report) { BugReport.find_by(inbound_email_id: inbound_email.id) }
  let(:bug_report_reply) { FactoryBot.create(:bug_report_reply_outbound, bug_report:, body: "Fixed it, thanks") }

  it "sends the reply threaded under the report once its inbound email is gone, and threads the BCC and the sender's answer onto it" do
    bug_report_reply
    original_message_id = inbound_email.message_id
    inbound_email.destroy!
    ActionMailer::Base.deliveries = []
    described_class.new.perform(bug_report_reply.id)

    mail = ActionMailer::Base.deliveries.last
    expect(mail).to have_attributes(to: ["reporter@example.com"], from: ["support@bikeindex.org"],
      reply_to: ["support@bikeindex.org"], bcc: ["support@bikeindex.org"], subject: "Re: Search is broken",
      in_reply_to: original_message_id, references: original_message_id, tag: "bug_report_reply")
    expect(mail.body.to_s).to eq "Fixed it, thanks"
    expect(bug_report_reply.notification.reload).to have_attributes(delivery_status: "delivery_success", message_id: be_present)

    expect { receive_inbound_email_from_source(mail.to_s) }.not_to change(BugReport, :count)
    expect(bug_report_reply.reload.message_id).to eq mail.message_id

    answer = Mail.new(from: "Reporter <reporter@example.com>", to: "support@bikeindex.org", subject: "Re: Search is broken",
      in_reply_to: mail.message_id, references: [original_message_id, mail.message_id], body: "Still broken")
    expect { receive_inbound_email_from_source(answer.to_s) }.not_to change(BugReport, :count)

    expect(bug_report.replies.inbound.sole).to have_attributes(email: "reporter@example.com", from_name: "Reporter",
      body: "Still broken", message_id: answer.message_id, inbound_email_id: ActionMailbox::InboundEmail.last.id)
  end

  context "from an email banned sender" do
    let(:reporter) { FactoryBot.create(:user_confirmed, email: "reporter@example.com") }

    it "doesn't send, banned by the reporter's ban rather than the admin's" do
      FactoryBot.create(:email_ban, user: reporter)
      expect(bug_report.user).to eq reporter
      ActionMailer::Base.deliveries = []
      described_class.new.perform(bug_report_reply.id)

      expect(ActionMailer::Base.deliveries).to be_empty
      expect(bug_report_reply.notification.reload.delivery_status).to eq "delivery_banned"
    end
  end
end
