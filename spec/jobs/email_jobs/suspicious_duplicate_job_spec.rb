require "rails_helper"

RSpec.describe EmailJobs::SuspiciousDuplicateJob, type: :job do
  let(:instance) { described_class.new }
  let(:manufacturer) { FactoryBot.create(:manufacturer) }
  let(:stolen_bike) { FactoryBot.create(:stolen_bike, manufacturer:, serial_number: "WTU123C4567", frame_model: "Stolen Model") }
  let(:user) { FactoryBot.create(:user_confirmed) }
  let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, user:, manufacturer:, serial_number: "WTU123C4567", frame_model: "Roadster") }
  let!(:suspicious_duplicate) { SuspiciousDuplicate.create!(bike:, stolen_bike:, user:, confirmer: FactoryBot.create(:superuser)) }

  before { ActionMailer::Base.deliveries = [] }

  it "emails the owner once, without the stolen registration's details" do
    expect {
      instance.perform(suspicious_duplicate.id)
      instance.perform(suspicious_duplicate.id)
    }.to change(Notification, :count).by 1
    mail = ActionMailer::Base.deliveries.sole
    expect(mail.to).to eq([user.email])
    expect(mail.subject).to eq "This bike might belong to someone else"
    expect(mail.body.encoded).to include("Roadster", "reply")
    expect(mail.body.encoded).not_to include("Stolen Model", stolen_bike.owner_email)
    expect(Notification.last).to have_attributes(kind: "suspicious_duplicate", notifiable: suspicious_duplicate, user_id: user.id,
      bike_id: bike.id, delivery_status: "delivery_success")
  end
end
