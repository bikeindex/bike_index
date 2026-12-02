require "rails_helper"

RSpec.describe Admin::SuspiciousDuplicatesController, type: :request do
  include_context :request_spec_logged_in_as_superuser

  base_url = "/admin/suspicious_duplicates"
  let(:manufacturer) { FactoryBot.create(:manufacturer) }
  let(:stolen_bike) { FactoryBot.create(:stolen_bike, manufacturer:, serial_number: "WTU123C4567") }
  let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, manufacturer:, serial_number: "WTU123C4567") }

  it "confirms one from its URL, lists it, and removes it" do
    get "#{base_url}/new", params: {bike_id: bike.id, stolen_bike_id: stolen_bike.id}
    expect(response.code).to eq "200"
    expect(response.body).to include("Confirm, hide it and email its owner")

    expect {
      post base_url, params: {bike_id: bike.id, stolen_bike_id: stolen_bike.id}
    }.to change(SuspiciousDuplicate, :count).by 1
    suspicious_duplicate = SuspiciousDuplicate.last
    expect(suspicious_duplicate).to have_attributes(bike_id: bike.id, stolen_bike_id: stolen_bike.id, user_id: bike.user_id,
      confirmer_id: current_user.id)
    expect(bike.reload.user_hidden).to be_truthy
    expect(EmailJobs::SuspiciousDuplicateJob.jobs.count).to eq 1

    get base_url
    expect(response.code).to eq "200"
    expect(assigns(:collection)).to eq([suspicious_duplicate])

    # Already confirmed
    get "#{base_url}/new", params: {bike_id: bike.id, stolen_bike_id: stolen_bike.id}
    expect(response.body).to include("This can&#39;t be confirmed")

    delete "#{base_url}/#{suspicious_duplicate.id}"
    expect(SuspiciousDuplicate.count).to eq 0
    expect(bike.reload.user_hidden).to be_falsey
  end

  it "doesn't confirm two registrations that aren't a stolen one and another" do
    expect {
      post base_url, params: {bike_id: stolen_bike.id, stolen_bike_id: bike.id}
    }.not_to change(SuspiciousDuplicate, :count)
    expect(response).to redirect_to("/admin/suspicious_duplicates/new?bike_id=#{stolen_bike.id}&stolen_bike_id=#{bike.id}")
  end
end
