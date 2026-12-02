require "rails_helper"

base_url = "/admin/mail_snippets"
RSpec.describe Admin::MailSnippetsController, type: :request do
  include_context :request_spec_logged_in_as_superuser
  let(:organization) { FactoryBot.create(:organization) }
  let(:valid_params) do
    {
      kind: MailSnippet.kinds.first,
      subject: "Mail Snippetted subject",
      body: "<p>Something</p>",
      organization_id: organization.id,
      is_enabled: false
    }
  end

  def parsed_body
    Capybara.string(response.body)
  end

  # The value the rendered kind combobox actually submits — must be an enum
  # label, since kind= rejects the integer-as-string a form would otherwise send
  def rendered_kind_value
    parsed_body.find("input[name='mail_snippet[kind]']", visible: :all).value
  end

  describe "index" do
    it "renders" do
      get base_url
      expect(response.status).to eq(200)
      expect(response).to render_template(:index)
    end
  end

  describe "new" do
    it "renders the kind and organization comboboxes" do
      get "#{base_url}/new"
      expect(response.status).to eq(200)
      expect(response).to render_template(:new)

      # scoped to the form, so the admin nav's own combobox doesn't count
      expect(parsed_body).to have_css("form fieldset.hw-combobox[data-controller='hw-combobox']", count: 2)
      expect(parsed_body).to have_css("input[type=hidden][name='mail_snippet[organization_id]']", visible: :all)
      # kind options carry enum labels, not the integer values kind= rejects
      expect(parsed_body).to have_css("[role='option'][data-value='custom']", visible: :all)
      expect(parsed_body).not_to have_css("[role='option'][data-value='0']", visible: :all)
      expect(rendered_kind_value).to eq "custom"
    end
  end

  describe "show" do
    let(:mail_snippet) { FactoryBot.create(:mail_snippet, kind: :custom) }

    it "redirects to edit" do
      get "#{base_url}/#{mail_snippet.id}"
      expect(response).to redirect_to(edit_admin_mail_snippet_url(mail_snippet))
    end

    context "with a newsletter" do
      let(:mail_snippet) { FactoryBot.create(:mail_snippet, kind: :newsletter, body: "<p>Some news</p>") }

      it "renders the email" do
        get "#{base_url}/#{mail_snippet.id}"
        expect(response.status).to eq 200
        expect(response.body).to include("<p>Some news</p>", "unsubscribe")
      end
    end
  end

  describe "edit" do
    let(:mail_snippet) { FactoryBot.create(:mail_snippet, kind: :custom) }

    it "renders with the kind combobox prefilled" do
      get "#{base_url}/#{mail_snippet.id}/edit"
      expect(response.status).to eq(200)
      expect(response).to render_template(:edit)

      kind_display = "#{MailSnippet.kind_humanized("custom")} - in #{MailSnippet.organization_email_for("custom")} emails"
      expect(parsed_body).to have_css("[data-hw-combobox-prefilled-display-value='#{kind_display}']")
      expect(rendered_kind_value).to eq "custom"
      expect(parsed_body).not_to have_css("iframe")
    end

    context "with a newsletter" do
      let(:mail_snippet) { FactoryBot.create(:mail_snippet, kind: :newsletter) }

      it "renders the email preview" do
        get "#{base_url}/#{mail_snippet.id}/edit"
        expect(parsed_body).to have_css("[data-page-preview-target='preview'] iframe[src='#{admin_mail_snippet_path(mail_snippet)}']")
      end
    end

    context "with an image" do
      let!(:public_image) { FactoryBot.create(:public_image, imageable: mail_snippet) }

      it "renders the images, with an uploader" do
        get "#{base_url}/#{mail_snippet.id}/edit"
        expect(response.body).to include("id=\"image-#{public_image.id}\"", "ENTER YOUR TEXT HERE",
          "data-ui--forms--files--upload-multiple-params-value=\"{&quot;mail_snippet_id&quot;:#{mail_snippet.id}}\"")
      end
    end

    context "with a stolen_notification_oauth snippet" do
      let(:mail_snippet) { FactoryBot.create(:mail_snippet, kind: :stolen_notification_oauth) }

      it "renders the doorkeeper_app_id combobox" do
        get "#{base_url}/#{mail_snippet.id}/edit"
        expect(response.status).to eq(200)
        expect(parsed_body).to have_css("input[type=hidden][name='mail_snippet[doorkeeper_app_id]']", visible: :all)
      end
    end
  end

  describe "create" do
    it "creates, submitting the kind value the combobox renders" do
      get "#{base_url}/new"
      params = valid_params.merge(kind: rendered_kind_value)

      expect { post base_url, params: {mail_snippet: params} }
        .to change(MailSnippet, :count).by(1)
      expect(flash[:errors]).to be_blank
      expect(MailSnippet.last).to have_attributes params
    end

    it "re-renders the form without a body" do
      expect { post base_url, params: {mail_snippet: valid_params.merge(body: "")} }.not_to change(MailSnippet, :count)

      expect(response.status).to eq 422
      expect(response).to render_template(:new)
      expect(response.body).to match(/Body can.+t be blank/)
    end
  end

  describe "update" do
    include_context :with_paper_trail

    let!(:mail_snippet) { FactoryBot.create(:mail_snippet) }
    it "updates, submitting the kind value the combobox renders" do
      get "#{base_url}/#{mail_snippet.id}/edit"
      # Post the exact kind the rendered combobox carries — a hand-built label
      # would mask the hidden field emitting a value kind= rejects
      params = valid_params.merge(kind: rendered_kind_value)

      patch "#{base_url}/#{mail_snippet.id}", params: {mail_snippet: params}

      expect(response).to redirect_to(edit_admin_mail_snippet_path(mail_snippet.to_param))
      expect(flash[:errors]).to be_blank
      mail_snippet.reload
      expect(mail_snippet).to have_attributes params
      version = mail_snippet.versions.last
      expect(version.event).to eq "update"
      expect(version.whodunnit).to eq current_user.id.to_s
    end
  end
end
