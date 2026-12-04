require "rails_helper"

base_url = "/admin/feedbacks"
RSpec.describe Admin::FeedbacksController, type: :request do
  let(:subject) { FactoryBot.create(:feedback) }
  include_context :request_spec_logged_in_as_superuser

  describe "index" do
    let!(:feedback) { FactoryBot.create(:feedback_serial_update_request) }

    it "renders" do
      get base_url
      expect(response.status).to eq(200)
      expect(response).to render_template(:index)
      expect(response.body).to include(feedback.name)
    end
  end

  describe "show" do
    it "renders, linking to its bug report" do
      get "#{base_url}/#{subject.to_param}"
      expect(response.status).to eq(200)
      expect(response).to render_template(:show)
      expect(Capybara.string(response.body)).to have_link("View Bug Report", href: "/admin/bug_reports/#{subject.bug_report.id}")
    end

    context "without a bug report" do
      let(:subject) { FactoryBot.create(:feedback_serial_update_request) }

      it "renders without the link" do
        get "#{base_url}/#{subject.to_param}"
        expect(response.status).to eq(200)
        expect(Capybara.string(response.body)).to have_no_link("View Bug Report")
      end
    end
  end
end
