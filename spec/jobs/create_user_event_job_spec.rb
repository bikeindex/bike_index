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

  context "deduped kinds" do
    let(:organization_id) { 12 }
    let!(:view) { FactoryBot.create(:user_event, kind: "registration_view", user:, organization_id:, bike_id: 42, created_at: time - 59.minutes) }
    let!(:hot_sheet_view) { FactoryBot.create(:user_event, kind: "hot_sheet_view", user:, organization_id:, created_at: time - 59.minutes) }

    it "skips a repeat within the period" do
      expect {
        described_class.new.perform("registration_view", user.id, organization_id, 42, time.to_f)
        described_class.new.perform("hot_sheet_view", user.id, organization_id, nil, time.to_f)
        described_class.new.perform("registration_view", user.id, organization_id, 43, time.to_f)
        described_class.new.perform("hot_sheet_view", user.id, 13, nil, time.to_f)
        described_class.new.perform("sticker_scan", user.id, organization_id, 42, time.to_f)
      }.to change(UserEvent, :count).by 3
      [view, hot_sheet_view].each { it.update(created_at: time - 61.minutes) }
      expect {
        described_class.new.perform("registration_view", user.id, organization_id, 42, time.to_f)
        described_class.new.perform("hot_sheet_view", user.id, organization_id, nil, time.to_f)
      }.to change(UserEvent, :count).by 2
    end
  end
end
