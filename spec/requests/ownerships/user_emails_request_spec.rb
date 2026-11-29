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
    expect(flash[:success]).to match(/sent a confirmation email to #{ownership.owner_email}/)
    user_email = current_user.user_emails.find_by(email: ownership.owner_email)
    expect(user_email.confirmed?).to be_falsey

    # Again resends, rather than adding the address twice
    expect {
      post create_path
    }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by(1)
    expect(current_user.user_emails.where(email: ownership.owner_email).count).to eq 1

    post "/user_emails/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
    expect(response).to redirect_to("/ownerships/#{ownership.id}")
    follow_redirect!
    expect(response).to redirect_to(edit_bike_url(ownership.bike))
    expect(ownership.reload.claimed).to be_truthy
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
