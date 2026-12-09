require "rails_helper"

RSpec.describe EmailJobs::NewsletterJob, type: :job do
  let!(:user) { FactoryBot.create(:user_confirmed, notification_newsletters: true) }
  let(:kind) { :newsletter }
  let!(:mail_snippet) do
    FactoryBot.create(:mail_snippet, kind:, subject: "Bike Index newsletter", body: "<p>some body</p>")
  end

  describe "perform" do
    before { ActionMailer::Base.deliveries = [] }
    let!(:user_no_newsletter) { FactoryBot.create(:user_confirmed) }
    let!(:user_unconfirmed) { FactoryBot.create(:user, notification_newsletters: true) }
    let(:user_sent) { FactoryBot.create(:user_confirmed, notification_newsletters: true) }
    let!(:notification) { Notification.create(user: user_sent, notifiable: mail_snippet, kind: :newsletter, delivery_status: :delivery_success) }
    let!(:notification_other_newsletter) do
      Notification.create(user:, notifiable: FactoryBot.create(:mail_snippet, kind: :newsletter), kind: :newsletter, delivery_status: :delivery_success)
    end
    let(:target_notification_attrs) do
      {kind: "newsletter", notifiable_type: "MailSnippet", notifiable_id: mail_snippet.id,
       user_id: user.id, delivery_status: "delivery_success"}
    end

    it "emails the subscribed users who haven't been sent it, once" do
      expect do
        described_class.new.perform(mail_snippet.id)
        described_class.new.perform(mail_snippet.id)
        expect(described_class.jobs.map { it["args"] }.uniq).to eq([[mail_snippet.id, false, user.id, user.id]])
        described_class.drain
      end.to change(Notification, :count).by 1

      expect(ActionMailer::Base.deliveries.count).to eq 1
      mail = ActionMailer::Base.deliveries.last
      expect(mail.subject).to eq(mail_snippet.subject)
      expect(mail.to).to eq([user.email])
      expect(mail.body.encoded).to match mail_snippet.body
      expect(Notification.last).to have_attributes(target_notification_attrs)
    end

    context "with more users than partitions" do
      let!(:users) { FactoryBot.create_list(:user_confirmed, described_class::PARTITIONS + 1, notification_newsletters: true) }

      it "splits their ids into ranges, emailing each of them once" do
        described_class.new.perform(mail_snippet.id)
        ranges = described_class.jobs.map { it["args"].last(2) }
        expect(ranges.count).to eq described_class::PARTITIONS
        expect([ranges.first.first, ranges.last.last]).to eq([user.id, users.last.id])
        described_class.drain

        expect(ActionMailer::Base.deliveries.map(&:to).flatten).to match_array([user, *users].map(&:email))
        expect(Notification.where(notifiable: mail_snippet, user: users).pluck(:delivery_status).uniq).to eq(["delivery_success"])
      end
    end

    context "with an unsettled notification from an earlier attempt" do
      let!(:notification_failed) { Notification.create(user:, notifiable: mail_snippet, kind: :newsletter, delivery_status: :delivery_failure) }

      it "sends it with that notification" do
        expect do
          described_class.new.perform(mail_snippet.id)
          described_class.drain
        end.to_not change(Notification, :count)

        expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[user.email]])
        expect(notification_failed.reload).to have_attributes(target_notification_attrs)
      end
    end

    context "with a user subscribed on mailchimp" do
      let(:user_mailchimp) { FactoryBot.create(:user_confirmed, notification_newsletters: true) }
      let!(:mailchimp_datum) do
        FactoryBot.create(:payment, user: user_mailchimp, kind: "donation")
        MailchimpDatum.find_or_create_for(user_mailchimp)
      end

      it "sends to them unless skipping mailchimp subscribed" do
        expect(mailchimp_datum.reload.subscribed?).to be_truthy

        described_class.new.perform(mail_snippet.id, true)
        described_class.drain
        expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[user.email]])

        described_class.new.perform(mail_snippet.id)
        described_class.drain
        expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[user.email], [user_mailchimp.email]])
      end
    end

    context "with a mail snippet that isn't a newsletter" do
      let(:kind) { :welcome }

      it "raises" do
        expect do
          described_class.new.perform(mail_snippet.id)
        end.to raise_error(ActiveRecord::RecordNotFound)
        expect(described_class.jobs).to be_empty
      end
    end
  end
end
