require "rails_helper"

RSpec.describe CreateUserEventJob, type: :job do
  let(:user) { FactoryBot.create(:user_confirmed) }
  let(:time) { Time.current - 1.hour }

  it "creates the event at the time it was enqueued" do
    expect {
      described_class.new.perform("hot_sheet_view", user.id, 12, nil, time.to_f)
    }.to change(UserEvent, :count).by 1
    expect(UserEvent.last).to have_attributes(kind: "hot_sheet_view", user_id: user.id, organization_id: 12, bike_id: nil)
    expect(UserEvent.last.created_at).to be_within(0.001).of time
  end

  context "registration_view" do
    let(:bike_id) { 42 }
    let!(:user_event) { FactoryBot.create(:user_event, kind: "registration_view", user:, bike_id:, created_at: time - 59.minutes) }

    it "skips a view of the same bike within the period" do
      expect {
        described_class.new.perform("registration_view", user.id, 12, bike_id, time.to_f)
        described_class.new.perform("registration_view", user.id, 12, 43, time.to_f)
        described_class.new.perform("sticker_scan", user.id, 12, bike_id, time.to_f)
      }.to change(UserEvent, :count).by 2
      user_event.update(created_at: time - 61.minutes)
      expect {
        described_class.new.perform("registration_view", user.id, 12, bike_id, time.to_f)
      }.to change(UserEvent, :count).by 1
    end
  end
end
