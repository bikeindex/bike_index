require "rails_helper"

RSpec.describe Organized::AmbassadorDashboardsController, type: :request do
  let(:current_organization) { FactoryBot.create(:organization_ambassador) }

  context "given an unauthenticated user" do
    describe "index" do
      it "redirects to the user homepage" do
        get organization_ambassador_dashboard_path(current_organization)
        expect(response).to redirect_to new_session_path
      end
    end
  end

  context "given an authenticated non-ambassador" do
    include_context :request_spec_logged_in_as_user
    let(:current_organization) { FactoryBot.create(:organization) }
    let(:current_user) { FactoryBot.create(:organization_user, organization: current_organization) }
    describe "index" do
      it "redirects to organization root path" do
        current_user.reload
        expect(OrganizationRole.default_organization(current_user)).to be_present
        get organization_ambassador_dashboard_path(current_organization)
        expect(response).to redirect_to organization_root_path(organization_id: current_organization)
      end
    end
  end

  context "given an authenticated ambassador" do
    include_context :request_spec_logged_in_as_ambassador
    describe "show" do
      it "renders the ambassador dashboard" do
        FactoryBot.create_list(:ambassador_task, 2)
        FactoryBot.create_list(:ambassador, 2, organization: current_organization)

        get organization_ambassador_dashboard_path(current_organization)

        expect(response.status).to eq(200)
        expect(assigns(:ambassadors).count).to eq(3)
        expect(response).to render_template(:show)
      end
      # The toggle's table cell raised a NameError calling current_organization, which a UI::Table cell can't reach
      it "renders a pending task's toggle" do
        assignment = FactoryBot.create(:ambassador_task_assignment, ambassador: current_user)

        get organization_ambassador_dashboard_path(current_organization)

        expect(response.status).to eq(200)
        expect(response.body).to include(organization_ambassador_task_assignment_path(current_organization, assignment))
      end
      context "has not accepted vendor terms" do
        let(:current_user) { FactoryBot.create(:ambassador, vendor_terms_of_service: false, organization: current_organization) }
        it "redirects to accept the terms" do
          get "/o/#{current_organization.slug}/ambassador_dashboard"
          expect(response).to redirect_to accept_vendor_terms_path
        end
      end
    end

    describe "resources" do
      it "renders the ambassador resources" do
        get resources_organization_ambassador_dashboard_path(current_organization)
        expect(response.status).to eq(200)
        expect(response).to render_template(:resources)
      end
    end

    describe "getting_started" do
      it "renders the ambassador resources" do
        get getting_started_organization_ambassador_dashboard_path(current_organization)
        expect(response.status).to eq(200)
        expect(response).to render_template(:getting_started)
      end
    end
  end

  context "given a non-ambassador super admin" do
    include_context :request_spec_logged_in_as_superuser

    describe "show" do
      it "renders the ambassador dashboard with ambassadors list" do
        FactoryBot.create_list(:ambassador_task, 2)
        FactoryBot.create_list(:ambassador, 2, organization: current_organization)

        get organization_ambassador_dashboard_path(current_organization)

        expect(response.status).to eq(200)
        expect(assigns(:ambassadors).count).to eq(2)
        expect(assigns(:suggested_activities).count).to eq(2)
        expect(assigns(:completed_activities).count).to eq(0)
        expect(response).to render_template(:show)
      end
    end

    describe "resources" do
      it "renders the ambassador resources template" do
        get resources_organization_ambassador_dashboard_path(current_organization)
        expect(response.status).to eq(200)
        expect(response).to render_template(:resources)
      end
    end

    describe "getting_started" do
      it "renders the ambassador getting started template" do
        get getting_started_organization_ambassador_dashboard_path(current_organization)
        expect(response.status).to eq(200)
        expect(response).to render_template(:getting_started)
      end
    end
  end
end
