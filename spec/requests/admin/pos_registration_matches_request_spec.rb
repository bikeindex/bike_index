# frozen_string_literal: true

require "rails_helper"

RSpec.describe Admin::PosRegistrationMatchesController, type: :request do
  include_context :request_spec_logged_in_as_superuser

  base_url = "/admin/pos_registration_matches"

  describe "#index" do
    let(:pos_bike) { FactoryBot.create(:bike_lightspeed_pos) }
    let(:duplicate_bike_group) { DuplicateBikeGroup.create }
    let(:owned_bike) { FactoryBot.create(:bike, :with_ownership_claimed, user: current_user) }
    let!(:merge_candidate) { PosRegistrationMatch.create!(duplicate_bike_group:, bike: owned_bike, pos_bike:) }
    let(:merger) { FactoryBot.create(:user) }
    let!(:review_candidate) do
      PosRegistrationMatch.create!(duplicate_bike_group:, bike: FactoryBot.create(:bike), pos_bike:, review_reasons: %w[stolen_history impounded],
        status: :merged, merged_at: Time.current, merger:)
    end

    it "lists matches and filters by bucket, reason and owner" do
      expect(review_candidate.reload).to have_attributes(bucket: "review_candidate", review_reasons: %w[stolen_history impounded])

      get base_url
      expect(response.status).to eq(200)
      expect(response).to render_template(:index)
      expect(assigns(:collection).pluck(:id)).to match_array([merge_candidate.id, review_candidate.id])
      expect(response.body).to include("Stolen history on the serial", merger.email)

      get base_url, params: {search_bucket: "merge_candidate"}
      expect(assigns(:collection).pluck(:id)).to eq([merge_candidate.id])

      get base_url, params: {search_reason: "impounded"}
      expect(assigns(:collection).pluck(:id)).to eq([review_candidate.id])

      get base_url, params: {search_reason: "not_a_reason"}
      expect(assigns(:collection).pluck(:id)).to match_array([merge_candidate.id, review_candidate.id])

      get base_url, params: {user_id: current_user.id}
      expect(assigns(:collection).pluck(:id)).to eq([merge_candidate.id])

      # Hidden registrations are out of the bike association's default scope
      owned_bike.update_column(:user_hidden, true)
      get base_url, params: {user_id: current_user.id}
      expect(response.body).to include(current_user.email)
    end
  end

  describe "#create" do
    let(:user) { FactoryBot.create(:user_confirmed) }
    let(:manufacturer) { FactoryBot.create(:manufacturer) }
    let!(:pos_bike) do
      FactoryBot.create(:bike_lightspeed_pos, owner_email: user.email, manufacturer:, serial_number: "WTU123C4567", created_at: Time.current - 30.days)
    end
    let!(:bike) do
      FactoryBot.create(:bike, :with_ownership_claimed, user:, manufacturer:, serial_number: "WTU123C4567", creation_state_origin: "web",
        claimed_at: Time.current)
    end
    # Not grouped by serial, as a registration from before duplicate grouping
    before { [pos_bike, bike].each(&:create_normalized_serial_segments) }

    it "matches a registration from before matching and asks the owner" do
      expect(bike.normalized_serial_segments.pluck(:duplicate_bike_group_id).compact).to be_empty
      expect {
        post base_url, params: {bike_ids: "#{bike.id},#{pos_bike.id}"}
      }.to change(PosRegistrationMatch, :count).by 1
      expect(PosRegistrationMatch.last).to have_attributes(bike_id: bike.id, pos_bike_id: pos_bike.id, status: "pending")
      expect(EmailJobs::PosRegistrationMatchJob.jobs.count).to eq 1
      expect(flash[:success]).to eq "Shop registration matches: 1 asking the owner"
    end

    it "refuses too many at once" do
      expect {
        post base_url, params: {bike_ids: (1..51).to_a.join(",")}
      }.not_to change(PosRegistrationMatch, :count)
      expect(flash[:error]).to match(/too many/)
    end

    it "says when there's no match" do
      expect { post base_url, params: {bike_ids: pos_bike.id.to_s} }.not_to change(PosRegistrationMatch, :count)
      expect(flash[:notice]).to match(/No match/)
    end
  end
end
