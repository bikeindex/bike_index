require "rails_helper"

base_url = "/organizations/signup"
RSpec.describe OrganizationSignupController, type: :request do
  let(:start_params) { {name: "Shifty Bike Shop", kind: "bike_shop", email: "org_admin@bikeindex.org"} }
  let(:address) { {street: "10544 82 Ave NW", city: "Edmonton", postal_code: "T6E 2A4", country_id: Country.canada_id, region_string: "AB"} }
  let(:details_params) { {website: "shiftybikes.com", phone: "7183839999", publicly_visible: "1", address_record_attributes: address} }

  def organization_signup = OrganizationSignup.order(:id).last

  def confirm_params = {signup_token: organization_signup.id_token, confirmation_token: organization_signup.reload.email_confirmation_token}

  def accepted_params = confirm_params.merge(terms_of_service: "1")

  def info_path(organization, **) = organization_info_path(organization_id: organization.to_param, **)

  it "creates the organization, and its admin's account, once the email is confirmed" do
    get "#{base_url}/new"
    expect(response.status).to eq 200
    expect(response.body).to include "Add your organization"
    get "#{base_url}?step=2"
    expect(response).to redirect_to "#{base_url}/new"

    expect {
      post base_url, params: {organization_signup: start_params.merge(name: "")}
    }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
    expect(response.status).to eq 422
    expect(response.body).to include "Organization name is required"
    expect(OrganizationSignup.count).to eq 0

    expect {
      post base_url, params: {organization_signup: start_params}
    }.to change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size).by 1
    expect(response).to redirect_to "#{base_url}?step=2"
    get "#{base_url}?step=2"
    expect(response.body).to include "a link to activate the organization"

    patch base_url, params: {organization_signup: details_params.merge(address_record_attributes: address.except(:street))}
    expect(response.status).to eq 422
    expect(response.body).to include "Please enter the organization&#39;s full address"

    patch base_url, params: {organization_signup: details_params}
    expect(response).to redirect_to "#{base_url}?step=finished"
    get "#{base_url}?step=finished"
    expect(response.body).to include "Check your email"
    expect(Organization.count).to eq 0
    expect(User.count).to eq 0

    ActionMailer::Base.deliveries = []
    EmailJobs::OrganizationSignupConfirmationJob.drain
    mail = ActionMailer::Base.deliveries.last
    expect(mail.to).to eq(["org_admin@bikeindex.org"])
    expect(mail.subject).to eq "Confirm your email to activate Shifty Bike Shop on Bike Index"
    expect(mail.html_part.decoded).to include "signup_token=#{organization_signup.id_token}"

    # Scanners follow the link, so it only renders the form that confirms
    get "#{base_url}/confirm", params: confirm_params
    expect(response.status).to eq 200
    expect(response.body).to include "Activate Shifty Bike Shop"
    expect(response.body).to include "Terms of Service for Organizations"
    expect(organization_signup.email_confirmed?).to be_falsey

    # The link just went out, so a bad one points at it rather than sending another
    expect {
      post "#{base_url}/confirm_email", params: confirm_params.merge(confirmation_token: "wrong")
    }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
    expect(response).to redirect_to base_url
    expect(flash[:error]).to eq "That link doesn't work anymore. Use the newest email we sent to org_admin@bikeindex.org, or send another below."

    post "#{base_url}/confirm_email", params: confirm_params
    expect(response).to redirect_to confirm_organization_signup_path(**confirm_params)
    expect(flash[:error]).to eq "Agree to the Terms of Service and the Terms of Service for Organizations to activate the organization"
    expect(organization_signup.email_confirmed?).to be_falsey
    expect(User.count).to eq 0

    post "#{base_url}/confirm_email", params: accepted_params
    organization = Organization.last
    user = User.last
    expect(response).to redirect_to info_path(organization)
    expect(user).to have_attributes(email: "org_admin@bikeindex.org", confirmed?: true, terms_of_service: true,
      accepted_vendor_terms_of_service?: true)
    expect(organization).to have_attributes(name: "Shifty Bike Shop", kind: "bike_shop", auto_user_id: user.id, show_on_map: true)
    expect(organization.locations.first.address_record).to have_attributes(address)
    expect(organization.organization_roles.pluck(:user_id, :role)).to eq([[user.id, "admin"]])
    expect(organization_signup.organization_id).to eq organization.id

    get response.location
    expect(response.status).to eq 200
    expect(Nokogiri::HTML(response.body).at_css("h1").text.squish).to eq "#{organization.short_name} Bike Index account is Active"
    expect(response.body).to include register_organization_url(organization)

    post "#{base_url}/confirm_email", params: accepted_params
    expect(response).to redirect_to organization_manage_path(organization_id: organization.to_param)
    expect(flash[:notice]).to eq "Shifty Bike Shop is already active"
    # And the session's signup is done - a bare visit starts another
    get base_url
    expect(response).to redirect_to "#{base_url}/new"
  end

  context "a link that doesn't work, once the last email is a while old" do
    before do
      post base_url, params: {organization_signup: start_params}
      patch base_url, params: {organization_signup: details_params}
      organization_signup.update(email_confirmation_sent_at: 6.minutes.ago)
    end

    it "sends a new one, and the finished page can ask for one too" do
      expect {
        post "#{base_url}/confirm_email", params: confirm_params.merge(confirmation_token: "wrong")
      }.to change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size).by 1
      expect(flash[:error]).to eq "That link doesn't work anymore, so we've emailed a new one to org_admin@bikeindex.org."
      get "#{base_url}?step=finished"
      expect(response.body).to include "Send it again"

      expect { post "#{base_url}/resend" }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
      expect(flash[:notice]).to match(/in the last few minutes/)

      organization_signup.update(email_confirmation_sent_at: 6.minutes.ago)
      expect { post "#{base_url}/resend" }.to change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size).by 1
      expect(response).to redirect_to "#{base_url}?step=finished"
      expect(flash[:success]).to eq "We've sent a new link to org_admin@bikeindex.org."
    end

    it "doesn't open the signup to another browser" do
      other_browser = open_session
      other_browser.post "#{base_url}/confirm_email", params: confirm_params.merge(confirmation_token: "wrong")
      other_browser.get base_url
      expect(other_browser.response.location).to eq "http://www.example.com#{base_url}/new"
    end
  end

  it "says so when a link takes over from the signup this browser was on" do
    post base_url, params: {organization_signup: start_params}
    first_confirm_params = accepted_params
    get "#{base_url}/new", params: {restart: true}
    post base_url, params: {organization_signup: start_params.merge(name: "Pedal Pushers", email: "pedal@bikeindex.org")}

    post "#{base_url}/confirm_email", params: first_confirm_params
    expect(response).to redirect_to "#{base_url}?step=2"
    expect(flash[:notice]).to eq "You're now finishing Shifty Bike Shop. To finish Pedal Pushers too, open the link in its email."
  end

  # Turnstile only challenges risky domains, so the cap is all that's left for the rest
  it "sends a changed address its link straight away, up to the cap" do
    post base_url, params: {organization_signup: start_params}
    expect(EmailJobs::OrganizationSignupConfirmationJob.jobs.count).to eq 1
    post base_url, params: {organization_signup: start_params}
    expect(EmailJobs::OrganizationSignupConfirmationJob.jobs.count).to eq 1

    %w[two three four five six].each do |name|
      post base_url, params: {organization_signup: start_params.merge(email: "#{name}@bikeindex.org")}
    end
    expect(EmailJobs::OrganizationSignupConfirmationJob.jobs.count).to eq OrgServices::Signup::MAX_CONFIRMATION_EMAILS
    expect(OrganizationSignup.last.email).to eq "six@bikeindex.org"
    get response.location
    expect(response.body).to include "none of them went to six@bikeindex.org"
    expect(response.body).to_not include "emailed six@bikeindex.org"

    expect { post "#{base_url}/resend" }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
    expect(flash[:error]).to match(/can't send another/)
  end

  context "a risky email, with the challenge configured" do
    before do
      stub_const("Integrations::Turnstile::ENABLED", true)
      stub_const("Integrations::Turnstile::SECRET_KEY", "1x0000000000000000000000000000000AA")
    end

    it "saves nothing, so nothing else in the flow can send the email, until the challenge is answered" do
      post base_url, params: {organization_signup: start_params.merge(email: "rider@yahoo.com")}
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include "not a robot"
      expect(response.body).to include "Shifty Bike Shop"
      expect(OrganizationSignup.count).to eq 0
      get "#{base_url}?step=2"
      expect(response).to redirect_to "#{base_url}/new"

      VCR.use_cassette("integrations_turnstile-verified") do
        post base_url, params: {:organization_signup => start_params.merge(email: "rider@yahoo.com"),
                                "cf-turnstile-response" => "XXXX.DUMMY.TOKEN.XXXX"}
      end
      expect(response).to redirect_to "#{base_url}?step=2"
    end
  end

  it "picks the signup back up from any signup link, unless asked to start over" do
    post base_url, params: {organization_signup: start_params}
    get "/organizations/new"
    expect(response).to redirect_to new_organization_signup_path
    get response.location
    expect(response).to redirect_to base_url
    get base_url
    expect(response).to redirect_to "#{base_url}?step=2"
    expect(OrganizationSignup.count).to eq 1

    get "#{base_url}?step=1"
    expect(response.body).to include "Start a different organization instead"
    get "#{base_url}/new", params: {restart: true}
    expect(response.body).to_not include "Start a different organization instead"
    post base_url, params: {organization_signup: start_params.merge(name: "Shifty Bikes East")}
    expect(OrganizationSignup.pluck(:name)).to match_array ["Shifty Bike Shop", "Shifty Bikes East"]
  end

  it "preselects a creatable kind from the link, but keeps one already chosen" do
    get "#{base_url}/new", params: {kind: "ambassador"}
    expect(Capybara.string(response.body)).to_not have_css("input[name='organization_signup[kind]'][checked]")
    get "#{base_url}/new", params: {kind: "bike_advocacy"}
    expect(Capybara.string(response.body)).to have_css("input[value=bike_advocacy][checked]")
    expect(OrganizationSignup.count).to eq 0

    post base_url, params: {organization_signup: start_params}
    get "#{base_url}/new", params: {kind: "bike_advocacy"}
    expect(organization_signup.reload.kind).to eq "bike_shop"
  end

  context "the link clicked in another browser before step 2 is finished" do
    let!(:organization_signup) { FactoryBot.create(:organization_signup_started) }
    before { OrgServices::Signup.send_confirmation_email(organization_signup) }

    it "signs them in there to finish, and step 2 finished there creates the organization" do
      post "#{base_url}/confirm_email", params: accepted_params
      expect(response).to redirect_to "#{base_url}?step=2"
      expect(flash[:notice]).to be_blank
      expect(Organization.count).to eq 0
      expect(User.last.email).to eq "org_admin@bikeindex.org"

      get "#{base_url}?step=2"
      expect(response.body).to include "Your email is confirmed"
      patch base_url, params: {organization_signup: details_params}
      organization = Organization.last
      expect(response).to redirect_to info_path(organization)
      expect(organization.organization_roles.first.user_id).to eq User.last.id
    end
  end

  it "creates the organization when step 2 is finished in the browser that started it, after the link was clicked elsewhere" do
    post base_url, params: {organization_signup: start_params}
    phone = open_session
    phone.post "#{base_url}/confirm_email", params: accepted_params
    # redirect_to matches the example's own session, so the phone's is read off its response
    expect(phone.response.location).to eq "http://www.example.com#{base_url}?step=2"

    patch base_url, params: {organization_signup: details_params}
    organization = Organization.last
    expect(organization.organization_roles.first.user.email).to eq "org_admin@bikeindex.org"
    expect(response).to redirect_to new_session_path(email: "org_admin@bikeindex.org")
    expect(flash[:notice]).to eq "Shifty Bike Shop is active! Sign in as org_admin@bikeindex.org to manage it."
    # Signing in picks up where finishing here would have gone
    expect(session[:return_to]).to eq info_path(organization)
    get response.location
    expect(Capybara.string(response.body)).to have_field("session[email]", with: "org_admin@bikeindex.org")

    # And the phone, still on step 2, goes to the organization
    phone.get "#{base_url}?step=2"
    expect(phone.response.location).to eq organization_manage_url(organization_id: organization.to_param)
  end

  context "the name is taken before the link is clicked" do
    let!(:organization_signup) { FactoryBot.create(:organization_signup_details_completed) }
    before do
      OrgServices::Signup.send_confirmation_email(organization_signup)
      FactoryBot.create(:organization, name: "Shifty Bike Shop")
    end

    it "says so, and renaming finishes it" do
      post "#{base_url}/confirm_email", params: accepted_params
      expect(response).to redirect_to "#{base_url}?step=1"
      expect(flash[:error]).to match(/Another organization took the name Shifty Bike Shop/)

      # Nothing to resend to a proven address - it finishes, and says why it can't
      expect { post "#{base_url}/resend" }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
      expect(response).to redirect_to "#{base_url}?step=1"
      expect(flash[:error]).to match(/Another organization took the name Shifty Bike Shop/)

      post base_url, params: {organization_signup: start_params.merge(name: "Shifty Bikes East")}
      organization = Organization.last
      expect(organization.name).to eq "Shifty Bikes East"
      expect(response).to redirect_to info_path(organization)
    end
  end

  it "goes back to step 2 from step 1 once the address is confirmed, without asking for another link" do
    post base_url, params: {organization_signup: start_params}
    post "#{base_url}/confirm_email", params: accepted_params
    expect(response).to redirect_to "#{base_url}?step=2"

    expect {
      post base_url, params: {organization_signup: start_params}
    }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
    expect(response).to redirect_to "#{base_url}?step=2"
    expect(flash[:error]).to be_blank
  end

  it "doesn't tell a filled honeypot that it's out of links" do
    expect {
      post base_url, params: {organization_signup: start_params, additional: "filled"}
    }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
    expect(response).to redirect_to "#{base_url}?step=2"
    expect(flash[:error]).to be_blank
  end

  context "an address at an SSO domain" do
    let(:start_params) { super().merge(email: "admin@sso.edu") }
    let(:sso_organization) do
      FactoryBot.create(:organization_with_organization_features,
        enabled_feature_slugs: ["saml_sso"], user_email_domain: "sso.edu")
    end
    before { FactoryBot.create(:organization_saml_configuration, :active, organization: sso_organization) }

    it "signs in at the identity provider, which brings them back to the link" do
      post base_url, params: {organization_signup: start_params}
      patch base_url, params: {organization_signup: details_params}
      link_params = confirm_params
      expect {
        post "#{base_url}/confirm_email", params: link_params.merge(terms_of_service: "1")
      }.to_not change(User, :count)
      expect(response).to redirect_to saml_init_path(org_slug: sso_organization.to_param)
      expect(session[:return_to]).to eq confirm_organization_signup_path(**link_params, terms_of_service: "1")
      expect(organization_signup.reload.email_confirmed?).to be_falsey
    end
  end

  context "the link clicked again in a browser that isn't signed in" do
    let!(:organization_signup) { FactoryBot.create(:organization_signup_details_completed) }
    before { OrgServices::Signup.send_confirmation_email(organization_signup) }

    it "says the organization is active and asks to sign in" do
      token = organization_signup.reload.email_confirmation_token
      post "#{base_url}/confirm_email", params: accepted_params
      delete "/session"
      get "#{base_url}/confirm", params: {signup_token: organization_signup.id_token, confirmation_token: token}
      expect(response).to redirect_to new_session_path(email: "org_admin@bikeindex.org")
      expect(flash[:notice]).to eq "Shifty Bike Shop is active! Sign in as org_admin@bikeindex.org to manage it."
      expect(session[:return_to]).to eq organization_manage_path(organization_id: Organization.last.to_param)
    end
  end

  context "signed in" do
    include_context :request_spec_logged_in_as_user

    it "uses their email, which their account already confirmed" do
      get "#{base_url}/new"
      expect(response.body).to include current_user.email
      expect(response.body).to_not include "organization_signup[email]"
      expect(response.body).to_not include "We&#39;ll email you a link"
      expect {
        post base_url, params: {organization_signup: start_params}
      }.to_not change(EmailJobs::OrganizationSignupConfirmationJob.jobs, :size)
      expect(organization_signup.email).to eq current_user.email
      expect(response).to redirect_to "#{base_url}?step=2"
      get response.location
      expect(response.body).to_not include "a link to activate"
      expect(response.body).to_not include "Your email is confirmed"

      patch base_url, params: {organization_signup: details_params}
      organization = Organization.last
      expect(response).to redirect_to info_path(organization)
      expect(organization.organization_roles.first.user_id).to eq current_user.id
    end

    context "as an admin of another organization" do
      include_context :request_spec_logged_in_as_organization_admin
      let(:org_sidebar) { %(data-controller="shared-blocks--org-sidebar") }

      it "shows the regular navbar, then the new organization's sidebar once it exists" do
        get "/my_account"
        expect(response.body).to include org_sidebar

        get "#{base_url}/new"
        expect(response.status).to eq 200
        expect(response.body).to_not include org_sidebar
        post base_url, params: {organization_signup: start_params}
        get "#{base_url}?step=2"
        expect(response.status).to eq 200
        expect(response.body).to_not include org_sidebar

        get "/my_account"
        expect(response.body).to include org_sidebar
        expect(session[:passive_organization_id]).to eq current_organization.id

        current_user.update(accepted_vendor_terms_of_service: true)
        patch base_url, params: {organization_signup: details_params}
        organization = Organization.last
        expect(response).to redirect_to info_path(organization)
        get response.location
        expect(response.body).to include org_sidebar
        get "/my_account"
        expect(session[:passive_organization_id]).to eq organization.id
        expect(response.body).to include organization_registrations_path(organization_id: organization.to_param)
        expect(response.body).to_not include organization_registrations_path(organization_id: current_organization.to_param)
      end
    end

    context "arriving from lightspeed_interface" do
      it "offers the way back there once the organization exists" do
        get "/lightspeed_interface"
        get response.location
        # Unsaved until step 1 is, so the form carries it
        expect(Capybara.string(response.body)).to have_field("return_to", type: :hidden, with: lightspeed_interface_path)
        post base_url, params: {organization_signup: start_params, return_to: lightspeed_interface_path}
        patch base_url, params: {organization_signup: details_params}
        current_user.update(accepted_vendor_terms_of_service: true)
        organization = Organization.last
        expect(response).to redirect_to info_path(organization, return_to: lightspeed_interface_path)
        get response.location
        expect(response.body).to include "Continue where you were"
        expect(response.body).to include %(href="#{lightspeed_interface_path}")
      end
    end

    context "as someone other than the address emailed" do
      let!(:organization_signup) { FactoryBot.create(:organization_signup_details_completed) }
      before { OrgServices::Signup.send_confirmation_email(organization_signup) }

      it "doesn't spend the link until they choose to sign out" do
        token = organization_signup.reload.email_confirmation_token
        get "#{base_url}/confirm", params: confirm_params
        expect(response.body).to include "Sign out and activate"

        post "#{base_url}/confirm_email", params: accepted_params
        expect(response).to redirect_to confirm_organization_signup_path(**accepted_params)
        # The page itself says who's signed in, and offers to sign them out
        expect(flash[:error]).to be_blank
        expect(organization_signup.reload.email_confirmed?).to be_falsey

        post "#{base_url}/confirm_email", params: accepted_params.merge(confirmation_token: token, sign_out: true)
        organization = Organization.last
        expect(organization.organization_roles.first.user.email).to eq "org_admin@bikeindex.org"
        expect(response).to redirect_to info_path(organization)
      end
    end
  end

  context "an unknown link" do
    it "starts a new signup" do
      get "#{base_url}/confirm", params: {signup_token: "unknown", confirmation_token: "x"}
      expect(response).to redirect_to "#{base_url}/new?restart=true"
    end
  end
end
