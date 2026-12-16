# frozen_string_literal: true

require "rails_helper"

RSpec.describe IdentifyController, type: :request do
  def page = Capybara.string(response.body)

  # the attributes of each RecordOfficerLookupJob enqueued, by its lookup's uuid
  def recorded = RecordOfficerLookupJob.jobs.map { it["args"] }

  let(:california) { {"HTTP_CF_IPCOUNTRY" => "US", "HTTP_CF_REGION" => "California", "HTTP_CF_IPCITY" => "Mill Valley"} }
  let(:uuid) { SecureRandom.uuid }

  before { stub_bikebook_catalog }

  describe "show" do
    it "detects the visitor's state, and asks for one outside the US" do
      get "/identify", headers: california
      expect(response).to have_http_status(:ok)
      expect(page).to have_css("h1", text: "Identify a bike").and have_text("California").and have_css("span", text: "· detected")
        .and have_css("form[action='/identify/check'] input[type=hidden][name=state][value='US-CA']", visible: :all)
        .and have_css("[data-controller='identify--scan']")

      get "/identify", params: {state: "US-CO", entry: "qr_other", qr_host: "northlinebikes.com"}, headers: california
      expect(page).to have_css("strong", text: "Colorado").and have_no_text("detected")
        .and have_css("input[type=hidden][name=qr_host][value='northlinebikes.com']", visible: :all)

      Country.netherlands
      get "/identify", headers: {"HTTP_CF_IPCOUNTRY" => "NL"}
      expect(page).to have_text("Identify covers US states for now")
    end
  end

  describe "check" do
    it "pre-fills a model's spec, tagged as Bike Book's until changed, and asks without one" do
      get "/identify/check", params: {state: "US-CA", vehicle_models: "m/aventon/2022/level-2", throttle_speed: "21"}
      expect(response).to have_http_status(:ok)
      expect(page).to have_text("Pre-filled for the Aventón Level 2 2022")
        .and have_field("pedals_work", with: "yes", checked: true, visible: :all)
        .and have_field("assist_speed", with: "20", checked: true, visible: :all)
        .and have_field("throttle_speed", with: "21", checked: true, visible: :all)
        .and have_field("watts", with: "500")
        .and have_css("[data-spec='20'][data-changed]", text: "Bike Book lists 20 mph for this model")
        .and have_css("[data-spec='yes']:not([data-changed])", text: "Do the pedals work?")
      lookup = page.find("input[name=lookup]", visible: :all).value
      expect(lookup).to match IdentifyController::UUID

      get "/identify/check", params: {state: "US-CA", search: "Northline Trail X"}
      expect(page).to have_text("Answer what you can see").and have_no_css("[data-spec]")
        .and have_css("input[name=search][value='Northline Trail X']", visible: :all)
    end
  end

  describe "result" do
    let(:params) { {state: "US-CA", vehicle_models: "m/aventon/2022/level-2", entry: "model_search", lookup: uuid, throttle_speed: "21", label: "class_2"} }

    it "shows the spec and what doesn't match it, and records the lookup without the rider or a precise place" do
      expect {
        get "/identify/result", params:, headers: california
        get "/identify/result", params:, headers: california
      }.to change(RecordOfficerLookupJob.jobs, :count).by 2
      expect(response).to have_http_status(:ok)
      expect(page).to have_css("h1", text: "Class 2 e-bike").and have_text("Aventón Level 2 · 2022")
        .and have_text("You reported a throttle top speed over 20 mph. Bike Book lists 20 mph for this model.")
        .and have_text("As described, it wouldn't qualify as a Class 2 e-bike in California.")
        .and have_text("A phone can't confirm a modification")
        .and have_css("form[action='/identify/registry'] input[name=lookup][value='#{uuid}']", visible: :all)
        .and have_link("See all California rules", href: "/ebike-rules/US/CA?vehicle_models=m/aventon/2022/level-2")
        .and have_css("[data-ui--copy-button-text-value*='Model: Level 2']")
        .and have_no_text("Help us add this bike")

      expect(recorded.map(&:first).uniq).to eq [uuid]
      expect(recorded.last.last).to eq("bikebook_model_id" => "m/aventon/2022/level-2", "manufacturer_class" => "class_2",
        "answers" => {"pedals_work" => "yes", "throttle" => "yes", "throttle_speed" => 21, "assist_speed" => 20, "watts" => 500, "label" => "class_2"},
        "result_class" => "not_e_bike", "mismatch" => true, "mismatch_reasons" => ["throttle_speed_over_spec"], "no_label" => false,
        "region" => "US-CA", "entry_method" => "model_search", "organization_id" => nil, "user_id" => nil, "search_text" => nil,
        "qr_host" => nil, "city" => "Mill Valley")
    end

    context "for a model Bike Book doesn't have" do
      let(:params) do
        {state: "US-CA", search: "Northline Trail X", entry: "qr_other", qr_host: "NorthlineBikes.com", lookup: uuid,
         throttle: "no", assist_speed: "20", pedals_work: "yes", watts: "500", label: "class_1"}
      end

      it "shows the bike as described, offers to send it to Bike Book, and records what was searched and the QR code's host" do
        get "/identify/result", params:, headers: {"HTTP_CF_IPCOUNTRY" => "US", "HTTP_CF_REGION" => "Oregon", "HTTP_CF_IPCITY" => "Bend"}
        expect(page).to have_text("“Northline Trail X” isn't in Bike Book yet")
          .and have_css("h1", text: "Class 1 e-bike").and have_text("Not checked against a manufacturer spec")
          .and have_text("Help us add this bike").and have_link("Sign in to send to Bike Book")
          .and have_text("The registry still works without a Bike Book match")
          .and have_link("See all California rules", href: "/ebike-rules/US/CA?manual=1&throttle=0&top_speed=20&watts=500")
          .and have_no_text("Doesn't match the spec")
        # a city where the visitor isn't, as they picked another state
        expect(recorded.last.last).to include("bikebook_model_id" => nil, "search_text" => "Northline Trail X", "qr_host" => "northlinebikes.com",
          "entry_method" => "qr_other", "result_class" => "class_1", "manufacturer_class" => nil, "city" => nil)
      end
    end

    context "signed in as a member of a law enforcement organization" do
      include_context :request_spec_logged_in_as_organization_user
      let(:current_organization) { FactoryBot.create(:organization, kind: "law_enforcement") }

      it "records who, and the organization they're with" do
        get "/identify/result", params: {vehicle_models: "m/aventon/2022/level-2", lookup: uuid}
        expect(page).to have_css("h1", text: "Class 2 e-bike").and have_no_text("Doesn't match the spec")
        expect(recorded.last.last).to include("user_id" => current_user.id, "organization_id" => current_organization.id, "mismatch" => false,
          "entry_method" => "model_search")
      end
    end

    it "renders when the lookup can't be recorded" do
      allow(RecordOfficerLookupJob).to receive(:perform_async).and_raise(RedisClient::CannotConnectError)
      get "/identify/result", params: {vehicle_models: "m/aventon/2022/level-2"}
      expect(response).to have_http_status(:ok)
    end
  end

  describe "registry" do
    let!(:bike) { FactoryBot.create(:stolen_bike, serial_number: "WTU123456") }

    it "opens a single match's page and records that a stolen bike matched, never the serial" do
      post "/identify/registry", params: {serial: "wtu 123456", lookup: uuid}
      expect(response).to redirect_to(RegistrationView.path(bike.id, user: nil, session: {}))
      expect(recorded).to eq [[uuid, {"serial_checked" => true, "stolen_match" => true}]]

      FactoryBot.create(:bike, serial_number: "WTU123456")
      post "/identify/registry", params: {serial: "WTU123456", lookup: "not-a-uuid"}
      expect(response).to redirect_to("/search/registrations?serial=WTU123456&stolenness=all")
      expect(RecordOfficerLookupJob.jobs.count).to eq 1
    end
  end

  describe "bikebook" do
    let(:params) { {state: "US-CA", search: "Northline Trail X", lookup: uuid, throttle: "no", assist_speed: "20", label: "class_1"} }

    it "needs an account" do
      expect { post "/identify/bikebook", params: }.not_to change(Feedback, :count)
      expect(response).to redirect_to(/session/)
    end

    context "signed in" do
      include_context :request_spec_logged_in_as_user

      it "sends it for the Bike Book team to review, and records that it was sent" do
        expect { post "/identify/bikebook", params: }.to change(Feedback, :count).by 1
        expect(response).to redirect_to(identify_result_path(params))
        expect(flash[:success]).to eq "Thanks. We'll review it and add it to Bike Book."
        expect(Feedback.last).to have_attributes(kind: "bikebook_correction", user_id: current_user.id,
          title: "Bike Book missing model: Northline Trail X", feedback_hash: include("searched" => "Northline Trail X", "region" => "US-CA"))
        expect(Feedback.last.body).to include("Answers: throttle: no, label: class_1, assist_speed: 20")
        expect(recorded).to eq [[uuid, {"sent_to_bikebook" => true}]]
      end
    end
  end

  describe "scanned" do
    let(:bike) { FactoryBot.create(:bike) }
    let!(:bike_sticker) { FactoryBot.create(:bike_sticker_claimed, bike:) }

    it "goes to the result for the bike's Bike Book model, else its page" do
      get "/identify/scanned/#{bike_sticker.code}"
      expect(response).to redirect_to(RegistrationView.path(bike.id, user: nil, session: {}, scanned_id: bike_sticker.code))

      sync_bikebook_models
      VehicleSpecification.create!(bike_obj: bike, bikebook_model: BikebookModel.find_by(catalog_id: "m/aventon/2022/level-2"))
      get "/identify/scanned/#{bike_sticker.code}", params: {state: "US-CA"}
      expect(response.location).to match(%r{/identify/result\?entry=qr_bike_index&lookup=\h{8}-.+&state=US-CA&vehicle_models=m%2Faventon%2F2022%2Flevel-2\z})
    end

    context "for a stolen bike" do
      let(:bike) { FactoryBot.create(:stolen_bike) }

      it "goes to its page, whatever its model" do
        sync_bikebook_models
        VehicleSpecification.create!(bike_obj: bike, bikebook_model: BikebookModel.find_by(catalog_id: "m/aventon/2022/level-2"))
        get "/identify/scanned/#{bike_sticker.code}"
        expect(response).to redirect_to(RegistrationView.path(bike.id, user: nil, session: {}, scanned_id: bike_sticker.code))
      end
    end

    it "says a sticker isn't found, or isn't linked to a bike" do
      get "/identify/scanned/nothing-here"
      expect(response).to redirect_to("/identify")
      expect(flash[:error]).to eq "We couldn't find a Bike Index sticker matching nothing-here."

      unlinked = FactoryBot.create(:bike_sticker)
      get "/identify/scanned/#{unlinked.code}", params: {state: "US-CA"}
      expect(response).to redirect_to("/identify?state=US-CA")
      expect(flash[:error]).to match(/isn't linked to a bike yet/)
    end
  end
end
