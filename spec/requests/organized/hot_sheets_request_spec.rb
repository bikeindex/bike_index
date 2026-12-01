require "rails_helper"

RSpec.describe Organized::HotSheetsController, type: :request do
  let(:base_url) { "/o/#{current_organization.to_param}/hot_sheet" }

  context "not signed in" do
    let(:current_organization) { FactoryBot.create(:organization) }
    it "redirects" do
      get base_url
      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to be_present
    end
  end

  context "organization not enabled" do
    include_context :request_spec_logged_in_as_organization_user
    let(:current_organization) { FactoryBot.create(:organization) }
    it "redirects" do
      get base_url
      expect(response).to redirect_to(organization_root_path)
      expect(flash[:error]).to be_present
    end
  end

  context "logged_in_as_organization_user" do
    include_context :request_spec_logged_in_as_organization_user
    let(:current_organization) { FactoryBot.create(:organization_with_organization_features, :in_nyc, enabled_feature_slugs: ["hot_sheet"]) }

    describe "show" do
      it "renders" do
        get base_url
        expect(response.status).to eq(200)
        expect(response).to render_template("show")
        expect(assigns(:hot_sheet).current?).to be_truthy
        expect(assigns(:current)).to be_truthy
        expect(assigns(:day)).to be_blank
        expect { CreateUserEventJob.drain }.to change(UserEvent, :count).by 1
        expect(UserEvent.last).to have_attributes(kind: "hot_sheet_view", user_id: current_user.id,
          organization_id: current_organization.id, bike_id: nil)
      end
      context "current hot_sheet" do
        let!(:hot_sheet) { FactoryBot.create(:hot_sheet, organization: current_organization) }
        it "renders" do
          get "#{base_url}?day=#{Time.current.to_date}"
          expect(response.status).to eq(200)
          expect(response).to render_template("show")
          expect(assigns(:hot_sheet)).to eq(hot_sheet)
          expect(assigns(:current)).to be_falsey
          expect(assigns(:day)).to eq Time.current.to_date
        end
      end
      context "with a bike recovered since the sheet was built" do
        let(:stolen_record) { FactoryBot.create(:stolen_record_recovered) }
        let!(:hot_sheet) do
          FactoryBot.create(:hot_sheet, organization: current_organization,
            stolen_record_ids: [stolen_record.id])
        end
        it "badges the recovery" do
          get "#{base_url}?day=#{Time.current.to_date}"
          expect(response.status).to eq(200)
          expect(assigns(:hot_sheet)).to eq hot_sheet
          expect(stolen_record.reload.recovered?).to be_truthy
          expect(response.body).to include("Bike was recovered!")
        end
      end
      context "organization doesn't have location" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["hot_sheet"]) }
        it "redirects with error" do
          get base_url
          expect(flash[:error]).to match(/location/i)
          expect(response).to redirect_to organization_root_path(current_organization)
          expect(current_organization.reload.hot_sheet_configuration).to be_valid
        end
      end
    end

    describe "edit" do
      it "redirects to the organization root path" do
        get "#{base_url}/edit"
        expect(response).to redirect_to(organization_root_path)
        expect(flash[:error]).to be_present
      end
    end
  end

  context "logged_in_as_organization_admin" do
    include_context :request_spec_logged_in_as_organization_admin
    let(:current_organization) { FactoryBot.create(:organization_with_organization_features, :in_nyc, enabled_feature_slugs: ["hot_sheet"]) }

    describe "show" do
      it "renders" do
        get base_url
        expect(response.status).to eq(200)
        expect(response).to render_template("show")
      end
      context "organization doesn't have location" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["hot_sheet"]) }
        it "redirects to edit, which renders the missing location alert rather than a flash" do
          get base_url
          expect(flash[:error]).to be_blank
          expect(response).to redirect_to edit_organization_hot_sheet_path(current_organization)
          expect(current_organization.reload.hot_sheet_configuration).to be_valid
        end
      end
    end

    describe "edit" do
      it "renders as html, even when Turbo asks for a stream" do
        get "#{base_url}/edit", headers: {"Accept" => "text/vnd.turbo-stream.html, text/html"}
        expect(response.status).to eq(200)
        expect(response.media_type).to eq "text/html"
        expect(response.body).to match("Hour to create Hot Sheet every day")
        expect(response.body).to_not match("Organization does not have a base location")
      end
      context "with configuration" do
        let!(:hot_sheet_configuration) { FactoryBot.create(:hot_sheet_configuration, organization: current_organization, is_on: true) }
        it "renders" do
          get "#{base_url}/edit"
          expect(response.status).to eq(200)
          expect(response.media_type).to eq "text/html"
          expect(response.body).to match("Recipients")
        end
      end
      context "organization doesn't have location" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["hot_sheet"]) }
        it "renders with the missing location alert" do
          get "#{base_url}/edit"
          expect(response.status).to eq(200)
          expect(response.media_type).to eq "text/html"
          expect(response.body).to match("Organization does not have a base location")
        end
      end
    end

    describe "update" do
      context "organization doesn't have location" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["hot_sheet"]) }
        it "renders the error" do
          put base_url, params: {hot_sheet_configuration: {is_on: true}}
          expect(response.status).to eq(200)
          expect(response.media_type).to eq "text/html"
          expect(response.body).to match(HotSheetConfiguration::MISSING_LOCATION_ERROR)
          expect(current_organization.reload.hot_sheet_on?).to be_falsey
        end
      end
      context "enabled after the send_hour" do
        let(:current_hour) { Time.current.in_time_zone("America/Guatemala").seconds_since_midnight / 3600 }
        let(:enabled_params) do
          {
            hot_sheet_configuration: {
              is_on: true,
              send_hour: current_hour.floor.to_s,
              timezone_str: "America/Guatemala",
              search_radius_miles: "1000.1"
            }
          }
        end
        it "creates and enables the features we expect" do
          expect(current_organization.hot_sheet_configuration).to be_blank
          Sidekiq::Job.clear_all
          expect {
            put base_url, params: enabled_params
          }.to change(HotSheetConfiguration, :count).by 1
          expect(flash[:success]).to be_present
          current_organization.reload
          expect(current_organization.hot_sheet_on?).to be_truthy
          hot_sheet_configuration = current_organization.hot_sheet_configuration
          expect(hot_sheet_configuration.send_hour).to eq current_hour.floor
          expect(hot_sheet_configuration.send_today_now?).to be_truthy
          expect(hot_sheet_configuration.timezone_str).to eq "America/Guatemala"
          expect(hot_sheet_configuration.search_radius_miles).to eq 1000.1

          expect(ProcessHotSheetJob.jobs.count).to eq 1
          expect(ProcessHotSheetJob.jobs.map { |j| j["args"] }.flatten).to eq([current_organization.id])
        end
        context "already sent today" do
          let!(:hot_sheet_configuration) { FactoryBot.create(:hot_sheet_configuration, organization: current_organization, is_on: false, timezone_str: "America/Los_Angeles") }
          # At certain times of the day, the timezone can cause the sheet_date to be different
          let(:sheet_date) { Time.current.in_time_zone(ActiveSupport::TimeZone["America/Guatemala"]).to_date }
          let!(:hot_sheet) { FactoryBot.create(:hot_sheet, organization: current_organization, sheet_date: sheet_date, delivery_status: "delivery_success") }
          it "does not send again" do
            expect(current_organization.hot_sheet_configuration).to eq hot_sheet_configuration
            Sidekiq::Job.clear_all
            expect {
              put base_url, params: enabled_params
            }.to_not change(HotSheetConfiguration, :count)
            expect(flash[:success]).to be_present
            current_organization.reload
            hot_sheet_configuration.reload
            expect(hot_sheet.reload.hot_sheet_configuration.id).to eq hot_sheet_configuration.id
            expect(hot_sheet_configuration.current_date).to eq hot_sheet.sheet_date
            expect(current_organization.hot_sheet_on?).to be_truthy
            expect(hot_sheet_configuration.send_hour).to eq current_hour.floor
            expect(hot_sheet_configuration.send_today_at).to be < Time.current
            expect(hot_sheet_configuration.send_today_now?).to be_falsey
            expect(hot_sheet_configuration.timezone_str).to eq "America/Guatemala"
            expect(hot_sheet_configuration.search_radius_miles).to eq 1000.1
            # Additional test, because we need to be sure that the timezone str is still parseable
            expect(hot_sheet_configuration.timezone).to eq ActiveSupport::TimeZone["America/Guatemala"]

            expect(ProcessHotSheetJob.jobs.count).to eq 0
          end
        end
      end
      context "already enabled" do
        let!(:hot_sheet_configuration) { FactoryBot.create(:hot_sheet_configuration, organization: current_organization, is_on: true, timezone_str: "America/Los_Angeles") }
        it "turns off if set off" do
          current_organization.update(search_radius_miles: 101)
          Sidekiq::Job.clear_all
          expect {
            put base_url, params: {
              hot_sheet_configuration: {
                is_on: "false",
                send_hour: 26,
                timezone_str: "Some weird thing",
                search_radius_kilometers: 401.5
              }
            }
          }.to_not change(HotSheetConfiguration, :count)
          expect(flash[:success]).to be_present
          current_organization.reload
          hot_sheet_configuration.reload
          expect(current_organization.hot_sheet_on?).to be_falsey
          expect(current_organization.hot_sheet_configuration).to be_present
          # We make the hour 0 if an invalid hour is passed
          expect(hot_sheet_configuration.send_hour).to eq 0
          # We round kms here, for display ease
          expect(hot_sheet_configuration.search_radius_kilometers).to eq 401
          # Because we don't actually store rounded numbers
          expect(hot_sheet_configuration.search_radius_miles).to be_within(0.1).of(249.5)
          expect(hot_sheet_configuration.timezone_str).to be_blank

          expect(ProcessHotSheetJob.jobs.count).to eq 0
        end
      end
    end
  end
end
