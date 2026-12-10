require "rails_helper"

RSpec.describe Organized::BaseController, type: :request do
  describe "#root" do
    context "not an ambassador organization" do
      include_context :request_spec_logged_in_as_organization_user

      it "redirects to the bikes page" do
        get "/o/#{current_organization.to_param}"
        expect(response).to redirect_to(organization_registrations_path(organization_id: current_organization.to_param))
        get "/user_root_url_redirect"
        expect(response).to redirect_to(organization_root_path(organization_id: current_organization.to_param))
      end
    end

    context "viewing an ambassador organization" do
      include_context :request_spec_logged_in_as_ambassador

      it "redirects to the ambassador dashboard" do
        get "/o/#{current_organization.to_param}"
        expect(response).to redirect_to(organization_ambassador_dashboard_path(organization_id: current_organization.to_param))
        get "/user_root_url_redirect"
        expect(response).to redirect_to(organization_root_path(organization_id: current_organization.to_param))
      end
    end

    context "law enforcement organization" do
      include_context :request_spec_logged_in_as_organization_user
      let(:current_organization) { FactoryBot.create(:organization, kind: "law_enforcement") }

      it "redirects to the ambassador dashboard" do
        expect(OrganizationRole.default_organization(current_user).law_enforcement?).to be_truthy
        get "/o/#{current_organization.to_param}"
        expect(response).to redirect_to(organization_registrations_path(organization_id: current_organization.to_param))
        get "/user_root_url_redirect"
        # every_bike_search_path, not the organization's own registrations
        expect(response).to redirect_to(search_registrations_path(stolenness: "all"))
      end
    end
  end

  describe "/dashboard" do
    include_context :request_spec_logged_in_as_organization_user
    def response_text = Nokogiri::HTML(response.body).text.squish

    let!(:bike) { FactoryBot.create(:bike_organized, :with_ownership, creation_organization: current_organization, created_at: Time.current - 2.days) }
    # Test the different organizations that have overview_dashboard? truthy
    context "organization with regional_bike_counts" do
      let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["regional_bike_counts"]) }
      it "renders" do
        current_organization.reload
        expect(current_organization.overview_dashboard?).to be_truthy
        get "/o/#{current_organization.to_param}/dashboard"
        expect(response.status).to eq 200
        expect(response.body).to match("<h1[^>]*>\\s*Dashboard\\s*</h1>")
      end
    end
    context "law enforcement with regional_bike_counts and a location" do
      let(:current_organization) do
        FactoryBot.create(:organization_with_organization_features, kind: "law_enforcement", enabled_feature_slugs: ["regional_bike_counts"],
          location_latitude: 37.906, location_longitude: -122.545)
      end
      let!(:bike_nearby) { FactoryBot.create(:bike, latitude: 37.91, longitude: -122.54, created_at: Time.current - 1.month) }
      let!(:bike_far) { FactoryBot.create(:bike, latitude: 40.7, longitude: -74.0, created_at: Time.current - 1.month) }

      it "counts the area, or only the organization's bikes" do
        current_organization.update_columns(location_latitude: 37.906, location_longitude: -122.545)
        bike.update_columns(latitude: 40.7, longitude: -74.0)
        get "/o/#{current_organization.to_param}/dashboard?search_distance=5"
        expect(response.status).to eq 200
        expect(response_text).to include("Police Dashboard", "Registered within 5 miles 1 bike or e-vehicle", "New no prior-year data")

        get "/o/#{current_organization.to_param}/dashboard?search_distance=5&search_only_organization=1&search_compare=0"
        expect(response.status).to eq 200
        expect(response_text).to include("Total registered 1 bike or e-vehicle")
        expect(response_text).to_not include("no prior-year data")

        get "/o/#{current_organization.to_param}/dashboard?search_distance=99999&period=all"
        expect(response.status).to eq 200
        expect(response_text).to include("Registered within 1,000 miles")
        expect(Nokogiri::HTML(response.body).at_css("input[type=hidden][name=search_compare]")["value"]).to eq "1"
      end
    end
    context "organization regional parent" do
      let(:current_organization) { FactoryBot.create(:organization, kind: "law_enforcement", search_radius_miles: 50) }
      let!(:organization_child1) { FactoryBot.create(:organization, kind: "law_enforcement", search_radius_miles: 3, parent_organization: current_organization) }
      let!(:bike) { FactoryBot.create(:bike_organized, creation_organization: organization_child1) }
      it "does not rendern" do
        current_organization.update(updated_at: Time.current)
        current_organization.reload
        expect(current_organization.parent?).to be_truthy
        expect(current_organization.overview_dashboard?).to be_falsey
        get "/o/#{current_organization.to_param}/dashboard"
        expect(response).to redirect_to(organization_registrations_path)
        # ... but it renders if the current_user is superuser
        FactoryBot.create(:superuser_ability, user: current_user)
        get "/o/#{current_organization.to_param}/dashboard"
        expect(response.status).to eq 200
        expect(response.body).to match("Police Dashboard")
        expect(response.body).to include("Feature not enabled — only visible as a superuser")
      end
    end
    context "organization with claimed_ownerships" do
      let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["claimed_ownerships"], created_at: Time.current - 2.years) }
      let(:claimed_at) { Time.current - 13.months }
      let!(:bike_claimed) { FactoryBot.create(:bike_organized, :with_ownership_claimed, creation_organization: current_organization, claimed_at: claimed_at, created_at: Time.current - 16.months) }
      it "renders" do
        bike_claimed.reload
        expect(bike_claimed.created_at).to be_within(5).of Time.current - 16.months
        expect(bike_claimed.current_ownership.claimed_at).to be_within(5).of claimed_at
        current_organization.reload
        expect(current_organization.overview_dashboard?).to be_truthy
        get "/o/#{current_organization.to_param}/dashboard"
        expect(response.status).to eq 200
        expect(assigns(:period)).to eq "year"
        expect(response_text).to include("0 registrations claimed by their owners")

        get "/o/#{current_organization.to_param}/dashboard?period=custom&start_time=#{Time.current - 2.years}&end_time=#{Time.current - 1.year}"
        expect(response.status).to eq 200
        expect(assigns(:period)).to eq "custom"
        expect(response_text).to include("1 registration claimed by its owner", "100% claimed")
      end
    end
    context "manufacturer_id" do
      let(:manufacturer) { FactoryBot.create(:manufacturer) }
      let(:current_organization) { FactoryBot.create(:organization, manufacturer_id: manufacturer.id) }
      it "redirects" do
        expect(current_organization.reload.official_manufacturer?).to be_falsey
        expect(current_organization.overview_dashboard?).to be_falsey
        get "/o/#{current_organization.to_param}/dashboard"
        expect(response).to redirect_to(organization_registrations_path)
      end
      context "with official_manufacturer" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, manufacturer_id: manufacturer.id, enabled_feature_slugs: ["official_manufacturer"]) }
        it "renders" do
          expect(manufacturer.reload.official_organization&.id).to eq current_organization.id
          expect(current_organization.reload.invoices.active.count).to eq 1
          expect(current_organization.official_manufacturer?).to be_truthy
          expect(current_organization.overview_dashboard?).to be_truthy
          expect(OrgServices::Displayer.bike_shop_display_integration_alert?(current_organization)).to be_falsey
          get "/o/#{current_organization.to_param}/dashboard"
          expect(response).to render_template(:manufacturer)
          expect(assigns(:period)).to eq "year"
          get "/o/#{current_organization.to_param}/dashboard?period=all"
          # Official manufacturers start at 2017
          expect(assigns(:start_time)).to be_within(1.day).of Time.parse("2017-1-1")
        end

        context "with organizations granting visibility" do
          let(:organization_member) { FactoryBot.create(:organization) }
          let(:organization_other) { FactoryBot.create(:organization) }
          before do
            [organization_member, organization_other].each do |organization|
              FactoryBot.create(:organization_manufacturer, organization:, manufacturer:, can_view_counts: true)
            end
            FactoryBot.create(:organization_role_claimed, user: current_user, organization: organization_member)
          end

          it "links only the organizations the user is a member of" do
            get "/o/#{current_organization.to_param}/dashboard"
            body = Capybara.string(response.body)
            expect(body).to have_link(organization_member.name, href: organization_dashboard_index_path(organization_id: organization_member.to_param))
            expect(body).to have_text(organization_other.name)
            expect(body).not_to have_link(organization_other.name)
            # A superuser sees the same links
            FactoryBot.create(:superuser_ability, user: current_user)
            get "/o/#{current_organization.to_param}/dashboard"
            expect(Capybara.string(response.body)).not_to have_link(organization_other.name)
          end
        end
      end
    end
  end

  describe "general alert" do
    include_context :request_spec_logged_in_as_organization_user
    let!(:b_param) { FactoryBot.create(:b_param_unfinished_registration, creator: current_user) }

    # The organization menu is positioned over the layout's usual spot for the alert
    it "renders once, inside the organization's content column" do
      get "/o/#{current_organization.to_param}/registrations"
      alerts = Nokogiri::HTML(response.body).css("[role=alert]")
        .select { |alert| alert.text.include?("isn't registered yet!") }

      expect(alerts.count).to eq 1
      expect(alerts.first.ancestors(".organized-wrap")).to be_present
    end
  end
end
