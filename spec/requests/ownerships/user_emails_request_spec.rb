require "rails_helper"

RSpec.describe Ownerships::UserEmailsController, type: :request do
  include_context :request_spec_logged_in_as_user
  let(:ownership) { FactoryBot.create(:ownership) }
  let(:claim_path) { "/ownerships/#{ownership.id}?t=#{ownership.token}" }
  let(:new_path) { "/ownerships/#{ownership.id}/user_email/new?t=#{ownership.token}" }
  let(:create_path) { "/ownerships/#{ownership.id}/user_email?t=#{ownership.token}" }
  before { RearGearType.fixed }

  def follow_claim_link
    get "/bikes/#{ownership.bike.id}", params: {t: ownership.token, email: ownership.owner_email}
    follow_redirect!
    expect(response.code).to eq("200")
    expect(Capybara.string(response.body).all(:link, "Claim bike").map { it["href"] }.uniq).to eq [claim_path]
  end

  it "adds the claim link's address to the account, and claims once it's confirmed" do
    follow_claim_link
    get claim_path
    expect(flash[:error]).to eq({translation_key: :signed_in_with_other_email, url: new_path,
                                  translation_args: {bike_type: "bike"}})
    follow_redirect!
    expect(response.body).to include("You are currently signed in with a different email address")

    get new_path
    expect(response.code).to eq("200")
    expect(response.body).to include("Add #{ownership.owner_email} to your account?")
    expect(response.body).to include("<strong>#{ownership.owner_email}</strong>", "<strong>#{current_user.email}</strong>")
    expect(Capybara.string(response.body)).to have_css("form[action='#{create_path}']")

    expect {
      post create_path
    }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by(1)
    expect(flash[:success]).to match(/confirmation email is on its way to #{ownership.owner_email}/)
    user_email = current_user.user_emails.find_by(email: ownership.owner_email)
    expect(user_email.confirmed?).to be_falsey

    # Pending, the claim and the page offer a resend
    get claim_path
    expect(flash[:notice]).to match(hash_including(translation_key: :claim_confirmation_pending, url: new_path))
    get new_path
    expect(response.body).to include("Confirm #{ownership.owner_email} to claim this bike", "Resend confirmation email")

    # Again resends, rather than adding the address twice
    expect {
      post create_path
    }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by(1)
    expect(current_user.user_emails.where(email: ownership.owner_email).count).to eq 1

    post "/user_emails/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
    expect(response).to redirect_to("/ownerships/#{ownership.id}")
    follow_redirect!
    expect(response).to redirect_to(edit_bike_url(ownership.bike))
    expect(flash[:notice]).to eq "#{ownership.owner_email} has been confirmed and added to your account."
    expect(flash[:success]).to match(/you just claimed it/)
    expect(ownership.reload.claimed).to be_truthy

    get claim_path
    expect(flash[:success]).to eq "You've already claimed this bike."
  end

  context "signed out" do
    let(:current_user) { false }

    it "returns to the add-email page after signing in" do
      get new_path
      expect(response).to redirect_to("/session/new")
      expect(session[:return_to]).to eq new_path
    end
  end

  def add_address(ownership)
    post "/ownerships/#{ownership.id}/user_email", params: {t: ownership.token}
    current_user.user_emails.find_by(email: ownership.owner_email)
  end

  def confirm(user_email)
    post "/user_emails/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
  end

  it "finishes each pending claim with its own address, and leaves later redirects alone" do
    other_ownership = FactoryBot.create(:ownership)
    first_user_email = add_address(ownership)
    second_user_email = add_address(other_ownership)
    expect(session[:return_to]).to be_blank

    confirm(second_user_email)
    expect(response).to redirect_to("/ownerships/#{other_ownership.id}")
    confirm(first_user_email)
    expect(response).to redirect_to("/ownerships/#{ownership.id}")
    expect(session[:claim_ownership_ids]).to be_blank
  end

  it "explains how to claim when confirmed in another browser" do
    user_email = add_address(ownership)
    reset!
    confirm(user_email)
    expect(response).to redirect_to("/my_account/edit")
    expect(flash[:success]).to eq({translation_key: :email_confirmed_unclaimed, url: "/ownerships/#{ownership.id}",
                                    translation_args: {user_email: ownership.owner_email, bike_type: "bike"}})
    follow_redirect!
    expect(response.body).to include("still needs to be claimed")
    expect(ownership.reload.claimed).to be_falsey
  end

  context "without the claim token" do
    it "goes to the ownership, which says it isn't theirs" do
      get "/ownerships/#{ownership.id}/user_email/new"
      expect(response).to redirect_to("/ownerships/#{ownership.id}")

      expect {
        post "/ownerships/#{ownership.id}/user_email"
      }.not_to change(UserEmail, :count)
      expect(response).to redirect_to("/ownerships/#{ownership.id}")

      get "/ownerships/#{ownership.id}"
      expect(flash[:error]).to match(/doesn't appear to be your bike/)
    end

    # The session outlives whoever followed the link, on a shared browser
    it "isn't offered after following the link earlier in the session" do
      follow_claim_link
      get "/ownerships/#{ownership.id}"
      expect(flash[:error]).to match(/doesn't appear to be your bike/)
      get "/ownerships/#{ownership.id}/user_email/new"
      expect(response).to redirect_to("/ownerships/#{ownership.id}")
    end
  end

  context "address with an unconfirmed account of its own" do
    before { FactoryBot.create(:user, email: ownership.owner_email) }

    it "says that account will be merged, and still claims once it's confirmed" do
      follow_claim_link
      get claim_path
      expect(flash[:error]).to match(hash_including(translation_key: :signed_in_with_other_account))
      follow_redirect!
      expect(response.body).to include("already has its own Bike Index account")

      get new_path
      expect(response.body).to include("that account will be merged into yours")

      post create_path
      user_email = current_user.user_emails.find_by(email: ownership.owner_email)
      post "/user_emails/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
      follow_redirect!
      expect(response).to redirect_to(edit_bike_url(ownership.bike))
      expect(ownership.reload.claimed).to be_truthy
    end
  end

  context "ownership with a confirmed account" do
    let(:owner) { FactoryBot.create(:user_confirmed, email: "owner-account@example.com") }
    let(:ownership) { FactoryBot.create(:ownership, owner_email: owner.email) }

    it "offers the claim, says that account will be merged, and claims before the merge runs" do
      expect(ownership.user_id).to eq owner.id
      follow_claim_link
      get claim_path
      expect(flash[:error]).to match(hash_including(translation_key: :signed_in_with_other_account))
      get new_path
      expect(response.body).to include("that account will be merged into yours")

      post create_path
      user_email = current_user.user_emails.find_by(email: owner.email)
      post "/user_emails/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
      follow_redirect!
      expect(response).to redirect_to(edit_bike_url(ownership.bike))
      expect(ownership.reload.claimed).to be_truthy
      expect(ownership.user_id).to eq current_user.id
      expect(UserJobs::MergeAdditionalEmailJob.jobs.map { it["args"] }).to eq([[user_email.id]])
    end
  end
end
