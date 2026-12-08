require "rails_helper"

RSpec.describe Admin::BulkImportsController, type: :request do
  let(:base_url) { "/admin/bulk_imports" }
  include_context :request_spec_logged_in_as_superuser

  describe "index" do
    let!(:bulk_import) { FactoryBot.create(:bulk_import) }
    it "renders" do
      get base_url
      expect(response).to be_ok
      expect(response).to render_template(:index)
      expect(flash).to_not be_present

      get base_url, params: {search_org_count: true}
      expect(response).to be_ok
      expect(response.body).to include("missing org!")
    end
    context "with an organization and a long filename" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:filename) { "Epicenter_Cycling_Mill_Valley_-_Bike_Index_Sales_Feed_20261203_-_MV.csv" }
      let!(:bulk_import) do
        Dir.mktmpdir do |dir|
          path = File.join(dir, filename)
          FileUtils.cp(Rails.root.join("public", "import_only_required.csv"), path)
          FactoryBot.create(:bulk_import, organization:, file: File.open(path))
        end
      end
      it "links the organization and its imports, and truncates the filename's middle" do
        get base_url
        page = Capybara.string(response.body)
        expect(page).to have_link(organization.name, href: "/admin/organizations/#{organization.id}")
        expect(page).to have_link("🔎", href: "/admin/bulk_imports?organization_id=#{organization.id}")
        expect(page).to have_css("span[title='#{filename}']", exact_text: "Epicenter_Cycling_Mill_Valley_...MV.csv")
      end
    end
    context "search_errors failed" do
      let!(:ascend_error) { FactoryBot.create(:bulk_import_ascend, import_errors: {ascend: "unable to associate"}) }
      let!(:line_error) { FactoryBot.create(:bulk_import_success, import_errors: {line: [2, "dddd"]}) }
      it "renders only blocking errors" do
        get base_url, params: {search_errors: "failed"}
        expect(response).to be_ok
        expect(assigns(:bulk_imports)).to eq([ascend_error])
      end
    end
  end

  describe "show" do
    let!(:bulk_import) { FactoryBot.create(:bulk_import) }
    it "renders" do
      get "#{base_url}/#{bulk_import.id}"
      expect(response).to be_ok
      expect(response).to render_template(:show)
      expect(Capybara.string(response.body)).to have_link(href: bulk_import.file_url, exact_text: "import_only_required.csv")
      expect(flash).to_not be_present
      action = "/admin/bulk_imports/#{bulk_import.id}?reprocess=true"
      expect(Capybara.string(response.body)).to have_css("form[action='#{action}'] input[name=_method][value=put]", visible: :hidden)
    end
    context "with matching rows" do
      let!(:bulk_import) { FactoryBot.create(:bulk_import, data: {"matched_count" => 3}) }
      it "renders the count" do
        get "#{base_url}/#{bulk_import.id}"
        expect(Capybara.string(response.body)).to have_text("3 rows matching existing registrations")
      end
    end
  end

  describe "new" do
    it "renders" do
      get "#{base_url}/new"
      expect(response).to be_ok
      expect(response).to render_template(:new)
      expect(flash).to_not be_present
      bulk_import = assigns(:bulk_import)
      expect(bulk_import.organization_id).to be_nil
      expect(bulk_import.no_notify).to be_falsey
      expect(bulk_import.allow_duplicate).to be_falsey
      expect(response.body).to include("bulk_import[allow_duplicate]")
    end
    context "passed params" do
      let(:current_organization) { FactoryBot.create(:organization) }
      it "includes them" do
        get "#{base_url}/new?organization_id=#{current_organization.slug}&no_notify=1"
        expect(response).to be_ok
        expect(response).to render_template(:new)
        expect(flash).to_not be_present
        bulk_import = assigns(:bulk_import)
        expect(bulk_import.organization_id).to eq current_organization.id
        expect(bulk_import.no_notify).to be_truthy
      end
    end
  end

  describe "create" do
    context "valid create" do
      let(:current_organization) { FactoryBot.create(:organization) }
      let(:file) { Rack::Test::UploadedFile.new(File.open(File.join("public", "import_all_optional_fields.csv"))) }
      let(:valid_attrs) { {file: file, organization_id: current_organization.id, no_notify: "1"} }
      it "creates" do
        expect {
          post base_url, params: {bulk_import: valid_attrs}
        }.to change(BulkImport, :count).by 1

        bulk_import = BulkImport.last
        expect(bulk_import.user).to eq current_user
        expect(bulk_import.file_url).to be_present
        expect(bulk_import.progress).to eq "pending"
        expect(bulk_import.organization).to eq current_organization
        expect(bulk_import.send_email).to be_falsey
        expect(bulk_import.allow_duplicate).to be_falsey
        expect(bulk_import.kind).to eq "organization_import"
        expect(BulkImportJob).to have_enqueued_sidekiq_job(bulk_import.id)
      end
      context "allow_duplicate checked" do
        it "creates" do
          expect {
            post base_url, params: {bulk_import: valid_attrs.merge(allow_duplicate: "1", no_notify: "false")}
          }.to change(BulkImport, :count).by 1

          bulk_import = BulkImport.last
          expect(bulk_import.user).to eq current_user
          expect(bulk_import.file_url).to be_present
          expect(bulk_import.progress).to eq "pending"
          expect(bulk_import.organization).to eq current_organization
          expect(bulk_import.send_email).to be_truthy
          expect(bulk_import.allow_duplicate).to be_truthy
          expect(bulk_import.kind).to eq "organization_import"
          expect(BulkImportJob).to have_enqueued_sidekiq_job(bulk_import.id)
        end
      end
    end
  end

  describe "update" do
    let!(:bulk_import) { FactoryBot.create(:bulk_import) }

    it "reenqueues" do
      Sidekiq::Job.clear_all
      expect {
        patch "#{base_url}/#{bulk_import.id}", params: {reprocess: true}
      }.to change(BulkImportJob.jobs, :count).by 1
      expect(flash[:success]).to be_present
      expect(BulkImportJob.jobs.map { |j| j["args"] }.flatten).to eq([bulk_import.id])
    end
  end
end
