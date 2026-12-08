require "rails_helper"

RSpec.describe BugReportsMailbox do
  include ActionMailbox::TestHelper

  let(:user) { FactoryBot.create(:user_confirmed) }

  it "creates a bug report from an inbound email" do
    expect do
      receive_inbound_email_from_mail(
        from: user.email,
        to: "bugs@bikeindex.org",
        subject: "Search is broken",
        body: "I searched and nothing happened"
      )
    end.to change(BugReport, :count).by 1

    expect(BugReport.last).to have_attributes(email: user.email, user_id: user.id,
      receiver: "bugs@bikeindex.org", subject: "Search is broken",
      body: "I searched and nothing happened",
      inbound_email_id: ActionMailbox::InboundEmail.last.id, message_id: ActionMailbox::InboundEmail.last.message_id)
    expect(BugReport.last.received_at).to be_present
    expect(BugReportAutoPrioritizeJob.jobs.map { it["args"] }).to eq([[BugReport.last.id]])
  end

  it "creates a bug report from an email to contact@" do
    expect do
      receive_inbound_email_from_mail(
        from: user.email,
        to: "contact@bikeindex.org",
        subject: "Question",
        body: "How do I register?"
      )
    end.to change(BugReport, :count).by 1

    expect(BugReport.last).to have_attributes(email: user.email, user_id: user.id,
      receiver: "contact@bikeindex.org", subject: "Question")
  end

  context "with attachments" do
    let(:mail) do
      Mail.new do
        from "Someone Reporting <someone@example.com>"
        to "bugs@bikeindex.org"
        subject "Broken image"
        body "See attached"
        add_file Rails.root.join("spec/fixtures/bike.jpg").to_s
        add_file filename: "server.log", content: "not an image"
      end
    end

    it "saves only the image attachments" do
      expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReport, :count).by 1

      bug_report = BugReport.last
      expect(bug_report).to have_attributes(email: "someone@example.com",
        from_name: "Someone Reporting", subject: "Broken image")
      expect(bug_report.body).to match "See attached"
      expect(bug_report.images.count).to eq 1
      expect(bug_report.images.first.filename.to_s).to eq "bike.jpg"
    end
  end

  context "sent by us, with the sender in Reply-To" do
    let(:mail) do
      Mail.new do
        from '"Bike Index" <contact@bikeindex.org>'
        reply_to "Sender Person <sender@example.com>"
        to "contact@bikeindex.org"
        subject "Bike Recovery"
        body "I got it back"
      end
    end

    it "attributes the report to the Reply-To" do
      expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReport, :count).by 1

      expect(BugReport.last).to have_attributes(email: "sender@example.com",
        from_name: "Sender Person", receiver: "contact@bikeindex.org", subject: "Bike Recovery")
    end
  end

  context "a feedback panel notification" do
    let(:mail) do
      Mail.new(from: "contact@bikeindex.org", reply_to: "sender@example.com", to: "contact@bikeindex.org",
        subject: "Found Bike", body: %(Help me\nread full message: https://bikeindex.org/admin/feedbacks/12))
        .tap { it[BugReportsMailbox::FEEDBACK_HEADER] = "12" }
    end

    it "links it to the feedback" do
      receive_inbound_email_from_source(mail.to_s)
      expect(BugReport.last).to have_attributes(feedback_id: 12, tags: [])
    end

    context "from someone else" do
      let!(:bug_report) { FactoryBot.create(:bug_report, feedback_id: 12, body: "Help me") }

      before { mail.from = "spammer@example.com" }

      it "ignores the header" do
        expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReport, :count).by 1

        expect(BugReport.last).to have_attributes(feedback_id: nil, email: "spammer@example.com")
        expect(bug_report.reload.body).to eq "Help me"
      end
    end

    context "with the feedback's bug report" do
      let!(:bug_report) do
        FactoryBot.create(:bug_report, feedback_id: 12, email: "sender@example.com", receiver: nil, body: "Help me")
      end

      it "associates the email with it" do
        expect { receive_inbound_email_from_source(mail.to_s) }.not_to change(BugReport, :count)

        expect(bug_report.reload).to have_attributes(inbound_email_id: ActionMailbox::InboundEmail.last.id,
          message_id: ActionMailbox::InboundEmail.last.message_id, receiver: "contact@bikeindex.org",
          email: "sender@example.com", subject: "Found Bike", body: %(Help me\nread full message: https://bikeindex.org/admin/feedbacks/12))
      end
    end

    context "forwarded, without the header" do
      let(:mail) do
        Mail.new(from: "staff@bikeindex.org", to: "contact@bikeindex.org", subject: "Fwd: Found Bike",
          body: %(Help me\nread full message: https://bikeindex.org/admin/feedbacks/12))
      end
      let!(:bug_report) { FactoryBot.create(:bug_report, feedback_id: 12) }

      it "creates a separate report" do
        expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReport, :count).by 1
        expect(BugReport.last).to have_attributes(feedback_id: nil, tags: [])
      end
    end
  end

  context "sent by us, without a Reply-To" do
    let(:mail) do
      Mail.new do
        from '"Bike Index" <contact@bikeindex.org>'
        to "contact@bikeindex.org"
        subject "Stolen notification blocked!"
        body "It was blocked"
      end
    end

    it "attributes the report to us" do
      expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReport, :count).by 1

      expect(BugReport.last).to have_attributes(email: "contact@bikeindex.org",
        from_name: "Bike Index", subject: "Stolen notification blocked!")
    end
  end

  context "with a Reply-To from someone outside our domain" do
    let(:mail) do
      Mail.new do
        from "Someone Reporting <someone@example.com>"
        reply_to "someone-else@example.com"
        to "bugs@bikeindex.org"
        subject "Hi"
        body "Hello"
      end
    end

    it "attributes the report to the From" do
      expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReport, :count).by 1

      expect(BugReport.last).to have_attributes(email: "someone@example.com",
        from_name: "Someone Reporting")
    end
  end

  context "addressed to another address" do
    it "still routes to a bug report" do
      expect do
        receive_inbound_email_from_mail(
          from: user.email, to: "support@bikeindex.org", subject: "Hi", body: "Hello"
        )
      end.to change(BugReport, :count).by 1

      expect(BugReport.last).to have_attributes(email: user.email, user_id: user.id,
        receiver: "support@bikeindex.org", subject: "Hi")
    end
  end

  context "a reply in a report's thread" do
    let!(:bug_report) { FactoryBot.create(:bug_report, message_id: "original@example.com") }
    let(:mail) do
      Mail.new do
        from "Someone Reporting <someone@example.com>"
        to "contact@bikeindex.org"
        subject "Re: Something is broken"
        in_reply_to "<our-reply@mtasv.net>"
        references "<original@example.com> <our-reply@mtasv.net>"
        body "Still broken"
        add_file Rails.root.join("spec/fixtures/bike.jpg").to_s
      end
    end

    it "adds it to the report" do
      expect { receive_inbound_email_from_source(mail.to_s) }.to change(BugReportReply, :count).by(1)
        .and change(BugReport, :count).by(0)

      expect(bug_report.replies.sole).to have_attributes(kind: "inbound", email: "someone@example.com",
        from_name: "Someone Reporting", message_id: mail.message_id, inbound_email_id: ActionMailbox::InboundEmail.last.id)
      expect(bug_report.replies.sole.body).to match "Still broken"
      expect(bug_report.replies.sole.images.map { it.filename.to_s }).to eq(["bike.jpg"])
    end

    context "on a resolved report" do
      let!(:bug_report) { FactoryBot.create(:bug_report, message_id: "original@example.com", status: :resolved) }

      it "reopens it" do
        receive_inbound_email_from_source(mail.to_s)
        expect(bug_report.reload.status).to eq "unprioritized"
      end
    end

    context "on an ignored report" do
      let!(:bug_report) { FactoryBot.create(:bug_report, message_id: "original@example.com", status: :ignored) }

      it "leaves it ignored" do
        receive_inbound_email_from_source(mail.to_s)
        expect(bug_report.reload.status).to eq "ignored"
      end
    end

    context "referencing only our reply" do
      let!(:bug_report) { FactoryBot.create(:bug_report, message_id: nil) }
      let!(:bug_report_reply) { FactoryBot.create(:bug_report_reply_outbound, bug_report:, message_id: "our-reply@mtasv.net") }

      it "adds it to the report" do
        expect { receive_inbound_email_from_source(mail.to_s) }.not_to change(BugReport, :count)

        expect(bug_report.replies.inbound.sole.message_id).to eq mail.message_id
      end
    end
  end

  context "the BCC of our reply" do
    let!(:bug_report_reply) { FactoryBot.create(:bug_report_reply_outbound, email: "someone@example.com") }
    let(:mail) do
      Mail.new(from: "contact@bikeindex.org", to: "someone@example.com", subject: "Re: Something is broken", body: "Fixed")
        .tap { it[BugReportsMailbox::REPLY_HEADER] = bug_report_reply.id.to_s }
    end

    it "records the Message-ID it was delivered with" do
      expect { receive_inbound_email_from_source(mail.to_s) }.not_to change(BugReport, :count)
      expect(bug_report_reply.reload.message_id).to eq mail.message_id
    end

    context "addressed to someone else" do
      before { mail.to = "other@example.com" }

      it "doesn't record it" do
        receive_inbound_email_from_source(mail.to_s)
        expect(bug_report_reply.reload.message_id).to be_nil
      end
    end
  end
end
