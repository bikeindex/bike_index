require "rails_helper"

RSpec.describe Organized::ManageImpoundingsController, type: :request do
  let(:base_url) { "/o/#{current_organization.to_param}/manage_impounding" }

  context "given an authenticated ambassador" do
    include_context :request_spec_logged_in_as_ambassador

    let(:org_root_path) { organization_root_path(organization_id: current_organization) }
    it "redirects to the organization root" do
      expect(get(base_url)).to redirect_to(org_root_path)
    end
  end

  context "logged_in_as_organization_user" do
    include_context :request_spec_logged_in_as_organization_user
    describe "index" do
      it "redirects to the organization root path" do
        get base_url
        expect(response).to redirect_to(organization_root_path)
        expect(flash[:error]).to be_present
      end
    end
  end

  context "logged_in_as_organization_admin" do
    include_context :request_spec_logged_in_as_organization_admin
    let(:impound_configuration) { FactoryBot.create(:impound_configuration) }
    let(:current_organization) { impound_configuration.organization }

    describe "show" do
      it "renders, sets active organization" do
        expect(current_organization.enabled?("impound_bikes")).to be_truthy
        get base_url
        expect(response).to redirect_to(edit_organization_manage_impounding_path(organization_id: current_organization.to_param))
        expect(assigns(:current_organization)).to eq current_organization
        expect(assigns(:passive_organization)).to eq current_organization
      end
    end

    describe "edit" do
      let(:impound_configuration) { FactoryBot.create(:impound_configuration, display_id_prefix: "BB-") }
      let(:form) { Capybara.string(response.body).find("form[action='/o/#{current_organization.to_param}/manage_impounding']") }

      it "renders the settings, with the next ID and a prefix preview" do
        get "#{base_url}/edit"
        expect(response.status).to eq(200)
        expect(response.body).to match(/impound settings/i)
        expect(assigns(:current_organization)).to eq current_organization
        expect(form).to have_field("impound_configuration[display_id_prefix]", with: "BB-")
        expect(form).to have_css("[data-org--impound-settings-target=nextId]", text: "BB-1")
        expect(form).to have_css("[data-org--impound-settings-target=unsaved].tw\\:hidden", visible: :all)
        expect(form["data-org--impound-settings-override-value"]).to be_nil
        expect(form.all("button[data-action='org--impound-settings#use']").map { it.text.strip }).to eq ["no prefix"]
        expect(response.body).to_not include "Impound location"
        expect(response.body).to_not include "Bulk import"
      end

      context "with previous prefixes" do
        before do
          FactoryBot.create(:impound_record, organization: current_organization, display_id_prefix: "2025-")
          FactoryBot.create(:impound_record, organization: current_organization)
          ImpoundRecord.where(display_id_prefix: "2025-").update_all(display_id_integer: 7)
        end

        it "offers the ones other than the current prefix as buttons that fill it in" do
          get "#{base_url}/edit"
          buttons = form.all("button[data-action='org--impound-settings#use']")
          expect(buttons.map { it["data-org--impound-settings-prefix-param"] }).to match_array(["2025-", ""])
          expect(JSON.parse(form["data-org--impound-settings-next-ids-value"])).to eq("2025-" => 8, "BB-" => 2)
          expect(form).to have_css("[data-org--impound-settings-target=nextId]", text: "BB-2")
        end

        context "with a display_id_next_integer" do
          before { impound_configuration.update(display_id_next_integer: 1212) }

          it "previews it for every prefix" do
            get "#{base_url}/edit"
            expect(form["data-org--impound-settings-override-value"]).to eq "1212"
            expect(form).to have_css("[data-org--impound-settings-target=nextId]", text: "BB-1212")
          end
        end
      end

      context "with feature gates" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: %w[impound_bikes impound_bikes_locations show_bulk_import_impound]) }
        let(:impound_configuration) { current_organization.fetch_impound_configuration }
        it "links to set locations, and bulk import, then names the default location" do
          get "#{base_url}/edit"
          expect(Capybara.string(response.body)).to have_link "Set impound locations", href: "/o/#{current_organization.to_param}/manage/locations"
          expect(Capybara.string(response.body)).to have_link "Import impounded vehicles", href: "/o/#{current_organization.to_param}/bulk_imports/new?kind=impounded"

          location = FactoryBot.create(:location, organization: current_organization, impound_location: true, default_impound_location: true)
          get "#{base_url}/edit"
          expect(Capybara.string(response.body)).to have_css("strong", text: location.name)
          expect(Capybara.string(response.body)).to have_link "Update locations"
        end
      end
      context "organization doesn't have access" do
        let(:current_organization) { FactoryBot.create(:organization) }
        it "redirects and flash errors" do
          expect(current_organization.reload.enabled?("impound_bikes")).to be_falsey
          get "#{base_url}/edit"
          expect(flash[:error]).to be_present
          expect(response).to redirect_to organization_root_path(organization_id: current_organization.to_param)
        end
      end
    end

    describe "update" do
      let(:update) do
        {
          display_id_prefix: "xXx3",
          public_view: true,
          display_id_next_integer: 324,
          email: "impounding@organization.com",
          expiration_period_days: 333
        }
      end
      it "updates" do
        patch base_url, params: {
          organization_id: current_organization.to_param,
          id: current_organization.to_param,
          impound_configuration: update
        }
        expect(response).to redirect_to edit_organization_manage_impounding_path(organization_id: current_organization.to_param)
        expect(flash[:success]).to be_present
        expect(impound_configuration.reload).to have_attributes update.except(:display_id_next_integer)
        # TODO: this should be updateable for organizations in the future. But skipping for now,
        # to be able to enable, we need to add validations that check that the display_id_next_integer
        expect(impound_configuration.display_id_next_integer).to eq nil
        expect(impound_configuration.expiration_period_days).to eq 333
      end
      context "other update" do
        let(:impound_configuration) { FactoryBot.create(:impound_configuration, public_view: true, email: "something@stuff.com", expiration_period_days: 12) }
        let(:update) { {public_view: "0", display_id_prefix: "1", email: " ", impound_configuration: nil, expiration_period_days: 0} }
        it "updates" do
          patch base_url, params: {
            organization_id: current_organization.to_param,
            id: current_organization.to_param,
            impound_configuration: update
          }
          expect(response).to redirect_to edit_organization_manage_impounding_path(organization_id: current_organization.to_param)
          expect(flash[:success]).to be_present
          impound_configuration.reload
          expect(impound_configuration.display_id_prefix).to eq "1"
          expect(impound_configuration.public_view).to be_falsey
          expect(impound_configuration.email).to eq nil
          expect(impound_configuration.expiration_period_days).to eq nil
        end
      end
    end
  end
end
