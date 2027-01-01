require "rails_helper"

RSpec.describe EmailJobs::PosRegistrationMergedJob, type: :job do
  let(:instance) { described_class.new }
  let(:match) { FactoryBot.create(:pos_registration_match, :different_email, status: :confirmed) }

  before do
    match.bike.update!(frame_model: "Roadster Deluxe")
    BikeJobs::MergePosRegistrationJob.new.perform(match.id)
    ActionMailer::Base.deliveries = []
  end

  it "emails the address the shop registered it to, once" do
    expect(match.reload.status).to eq "merged"
    expect {
      instance.perform(match.id)
      instance.perform(match.id)
    }.to change(Notification, :count).by 1
    expect(ActionMailer::Base.deliveries.map(&:to)).to eq([["shop-customer@example.com"]])
    # What the shop registered, not what the owner entered
    expect(match.pos_bike.reload.frame_model).to eq "Roadster Deluxe"
    expect(ActionMailer::Base.deliveries.last.body.encoded).not_to include("Roadster Deluxe")
    expect(Notification.last).to have_attributes(kind: "pos_registration_merged", notifiable: match, user_id: nil,
      message_channel_target: "shop-customer@example.com", bike_id: match.pos_bike_id, delivery_status: "delivery_success")
  end

  context "when that email's account asked for no email but theft alerts" do
    before { FactoryBot.create(:user_confirmed, email: "shop-customer@example.com", no_non_theft_notification: true) }

    it "doesn't send" do
      instance.perform(match.id)
      expect(ActionMailer::Base.deliveries.count).to eq 0
    end
  end

  context "when the shop's registration wouldn't have been emailed" do
    before { match.reload.update!(merge_record: match.merge_record.merge("pos_send_email" => false)) }

    it "doesn't send" do
      instance.perform(match.id)
      expect(ActionMailer::Base.deliveries.count).to eq 0
    end
  end

  context "when the shop's registration was really deleted" do
    before { match.pos_bike.really_destroy! }

    it "doesn't send" do
      instance.perform(match.id)
      expect(ActionMailer::Base.deliveries.count).to eq 0
    end
  end

  context "when the owner answered, with the same email" do
    let(:match) { FactoryBot.create(:pos_registration_match, status: :confirmed) }

    it "doesn't send" do
      expect(match.reload.status).to eq "merged"
      instance.perform(match.id)
      expect(ActionMailer::Base.deliveries.count).to eq 0
    end
  end
end
