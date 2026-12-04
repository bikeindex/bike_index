require "rails_helper"

RSpec.describe Backfills::BugReportRepliesJob, type: :job do
  include ActionMailbox::TestHelper

  describe "perform" do
    let(:admin) { FactoryBot.create(:superuser) }
    let(:original_email) do
      create_inbound_email_from_mail(from: "reporter@example.com", to: "contact@bikeindex.org",
        subject: "Search is broken", body: "Nothing happened")
    end
    let!(:bug_report) do
      FactoryBot.create(:bug_report, email: "reporter@example.com", inbound_email: original_email,
        message_id: original_email.message_id, created_at: 3.days.ago)
    end
    let!(:notification) do
      Notification.create!(kind: :bug_report_reply, notifiable: bug_report, user: admin,
        message_channel_target: "reporter@example.com", created_at: 2.days.ago)
    end
    let!(:notification_without_bcc) do
      Notification.create!(kind: :bug_report_reply, notifiable: bug_report, user: admin,
        message_channel_target: "reporter@example.com", created_at: 1.day.ago)
    end
    let(:bcc_mail) do
      Mail.new(from: "contact@bikeindex.org", to: "reporter@example.com", subject: "Re: Search is broken",
        in_reply_to: "<#{original_email.message_id}>", references: "<#{original_email.message_id}>", body: "Fixed, thanks")
        .tap { it[BugReportsMailbox::REPLY_HEADER] = bug_report.id.to_s }
    end
    let!(:bcc_email) { create_inbound_email_from_source(bcc_mail.to_s) }
    let(:answer_email) do
      create_inbound_email_from_source(Mail.new(from: "Reporter <reporter@example.com>", to: "contact@bikeindex.org",
        subject: "Re: Search is broken", in_reply_to: "<#{bcc_mail.message_id}>",
        references: "<#{original_email.message_id}> <#{bcc_mail.message_id}>", body: "Still broken").to_s)
    end
    let!(:answer_bug_report) do
      FactoryBot.create(:bug_report, email: "reporter@example.com", from_name: "Reporter", body: "Still broken",
        inbound_email: answer_email, message_id: answer_email.message_id, received_at: 12.hours.ago)
    end
    let!(:answer_notification) do
      Notification.create!(kind: :bug_report_reply, notifiable: answer_bug_report, user: admin,
        message_channel_target: "reporter@example.com")
    end
    let(:answer_bcc_mail) do
      Mail.new(from: "contact@bikeindex.org", to: "reporter@example.com", subject: "Re: Search is broken",
        in_reply_to: "<#{answer_email.message_id}>", references: "<#{answer_email.message_id}>", body: "Fixed for real")
        .tap { it[BugReportsMailbox::REPLY_HEADER] = answer_bug_report.id.to_s }
    end
    let!(:answer_bcc_email) { create_inbound_email_from_source(answer_bcc_mail.to_s) }
    let(:unrelated_email) do
      create_inbound_email_from_mail(from: "other@example.com", to: "contact@bikeindex.org", subject: "Hi", body: "Hello")
    end
    let!(:unrelated_bug_report) do
      FactoryBot.create(:bug_report, inbound_email: unrelated_email, message_id: unrelated_email.message_id)
    end

    it "stores our replies and folds the sender's into the report they answer" do
      answer_bug_report.images.attach(io: StringIO.new("fake image"), filename: "still-broken.png", content_type: "image/png")
      Sidekiq::Testing.inline! { described_class.perform_async }

      expect(BugReport.pluck(:id)).to match_array([bug_report.id, unrelated_bug_report.id])
      expect(unrelated_bug_report.replies).to be_empty

      replies = bug_report.replies.to_a
      expect(replies.map(&:kind)).to eq(%w[outbound outbound inbound outbound])
      expect(replies[0]).to have_attributes(notification:, body: "Fixed, thanks", message_id: bcc_mail.message_id,
        email: "reporter@example.com", created_at: be_within(1.second).of(notification.created_at))
      expect(replies[1]).to have_attributes(notification: notification_without_bcc, body: nil, message_id: nil)
      expect(replies[2]).to have_attributes(email: "reporter@example.com", from_name: "Reporter", body: "Still broken",
        message_id: answer_email.message_id, inbound_email_id: answer_email.id,
        created_at: be_within(1.second).of(answer_bug_report.received_at))
      expect(replies[2].images.map { it.filename.to_s }).to eq(["still-broken.png"])
      expect(replies[3]).to have_attributes(notification: answer_notification, body: "Fixed for real",
        message_id: answer_bcc_mail.message_id)
      expect(answer_notification.reload.notifiable).to eq bug_report

      expect { Sidekiq::Testing.inline! { described_class.perform_async } }.not_to change(BugReportReply, :count)
    end
  end
end
