require "rails_helper"

RSpec.describe CreateUserEventJob, type: :job do
  let(:user) { FactoryBot.create(:user_confirmed) }
  let(:time) { Time.current - 1.hour }

  it "creates the event at the time it was enqueued" do
    expect {
      described_class.new.perform("hot_sheet_view", user.id, 12, nil, time.to_i)
    }.to change(UserEvent, :count).by 1
    expect(UserEvent.last).to have_attributes(kind: "hot_sheet_view", user_id: user.id, organization_id: 12, bike_id: nil)
    expect(UserEvent.last.created_at).to be_within(1).of time
  end
end
