require "rails_helper"

RSpec.describe SuspiciousDuplicate, type: :model do
  let(:manufacturer) { FactoryBot.create(:manufacturer) }
  let(:stolen_bike) { FactoryBot.create(:stolen_bike, manufacturer:, serial_number: "WTU123C4567") }
  let(:user) { FactoryBot.create(:user_confirmed) }
  let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, user:, manufacturer:, serial_number: "WTU 123 C4567") }
  let(:suspicious_duplicate) { SuspiciousDuplicate.new(bike:, stolen_bike:, user:, confirmer: FactoryBot.create(:superuser)) }

  it "hides the registration, emails its owner, and keeps it and the account from being deleted" do
    expect(suspicious_duplicate.save).to be_truthy
    expect(bike.reload.user_hidden).to be_truthy
    expect(EmailJobs::SuspiciousDuplicateJob.jobs.map { it["args"] }).to eq([[suspicious_duplicate.id]])

    # The owner can't unhide it
    bike.update(marked_user_unhidden: true)
    expect(bike.reload.user_hidden).to be_truthy
    # or delete it
    FactoryBot.create(:feedback_bike_delete_request, bike:, user:)
    expect(bike.reload.deleted_at).to be_blank
    # or their account
    expect(user.reload.deletable?).to be_falsey
    # or transfer it away
    BikeServices::OwnershipTransferer.find_or_create(bike, updator: user, new_owner_email: "someone-else@example.com")
    expect(bike.reload.owner_email).to eq user.email
    expect(bike.user_hidden).to be_truthy
    expect(suspicious_duplicate.evidence).to include("owner_email" => user.email, "user_hidden" => false, "emails" => [user.email])

    # A superuser still can
    BikeJobs::BikeDeleterJob.new.perform(bike.id, false, FactoryBot.create(:superuser).id)
    expect(bike.reload.deleted_at).to be_present
  end

  it "restores the registration's visibility from before when removed" do
    bike.update(marked_user_hidden: true)
    suspicious_duplicate.save!
    suspicious_duplicate.destroy!
    expect(bike.reload.user_hidden).to be_truthy
  end

  context "when both registrations are the same owner's" do
    let(:stolen_bike) { FactoryBot.create(:stolen_bike, manufacturer:, serial_number: "WTU123C4567", owner_email: user.email) }

    it "isn't valid" do
      expect(suspicious_duplicate.save).to be_falsey
      expect(suspicious_duplicate.errors.full_messages).to include("Bike has the same owner")
    end
  end

  context "when the registration is stolen too" do
    let(:bike) { FactoryBot.create(:stolen_bike, manufacturer:, serial_number: "WTU123C4567") }

    it "isn't valid" do
      expect(suspicious_duplicate.save).to be_falsey
      expect(suspicious_duplicate.errors.full_messages).to include("Bike is stolen or impounded too")
    end
  end

  context "when the other registration isn't stolen or impounded" do
    let(:stolen_bike) { FactoryBot.create(:bike, manufacturer:, serial_number: "WTU123C4567") }

    it "isn't valid" do
      expect(suspicious_duplicate.save).to be_falsey
      expect(suspicious_duplicate.errors.full_messages).to include("Stolen bike isn't stolen or impounded")
    end
  end

  context "when the serial is different" do
    let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, user:, manufacturer:, serial_number: "WTU999") }

    it "isn't valid" do
      expect(suspicious_duplicate.save).to be_falsey
      expect(suspicious_duplicate.errors.full_messages).to include("Bike doesn't have the same manufacturer and serial")
    end
  end
end
