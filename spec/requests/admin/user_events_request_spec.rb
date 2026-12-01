require "rails_helper"

RSpec.describe Admin::UserEventsController, type: :request do
  base_url = "/admin/user_events"

  include_context :request_spec_logged_in_as_superuser

  describe "index" do
    let!(:user_event) { FactoryBot.create(:user_event, bike: FactoryBot.create(:bike)) }
    let!(:user_event_hot_sheet) { FactoryBot.create(:user_event, kind: :hot_sheet_view) }
    it "renders, filtering by kind and organization" do
      get base_url
      expect(response.status).to eq(200)
      expect(assigns(:user_events).pluck(:id)).to match_array([user_event.id, user_event_hot_sheet.id])

      get base_url, params: {search_kind: "hot_sheet_view", render_chart: true}
      expect(response.status).to eq(200)
      expect(assigns(:user_events).pluck(:id)).to eq([user_event_hot_sheet.id])
      expect(response.body).to include("&quot;name&quot;:&quot;Hot sheet view&quot;").or include('"name":"Hot sheet view"')
      expect(response.body).not_to match(/name(&quot;|"):(&quot;|")Registration view/)

      get base_url, params: {organization_id: user_event.organization_id}
      expect(assigns(:user_events).pluck(:id)).to eq([user_event.id])
    end
  end
end
