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

    context "for a Bike Book correction" do
      let(:bikebook_model) do
        BikebookModel.create!(catalog_id: "m/segway/2025/gt3-pro", manufacturer: FactoryBot.create(:manufacturer),
          name: "GT3 Pro", model_slug: "gt3-pro", first_year: 2025)
      end
      let(:feedback) do
        Feedback.create!(user:, kind: :bikebook_correction, bikebook_model:, title: "Bike Book correction: GT3 Pro", body: "Wrong top speed")
      end

      it "links the report to the feedback's model" do
        receive_inbound_email_from_source(AdminMailer.feedback_notification_email(feedback).to_s)
        expect(BugReport.last).to have_attributes(tags: %w[feedback], bikebook_model_id: bikebook_model.id)
      end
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
end
