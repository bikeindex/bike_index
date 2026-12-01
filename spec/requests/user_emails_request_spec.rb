require "rails_helper"

base_url = "/user_emails"
RSpec.describe UserEmailsController, type: :request do
  let(:user_email) { FactoryBot.create(:user_email, confirmation_token: "sometoken-or-something") }
  let(:user) { user_email.user }

  describe "resend_confirmation" do
    before { expect(user_email.confirmed?).to be_falsey }

    context "user who has user_email" do
      it "enqueues a job to send an additional email confirmation" do
        log_in(user)
        expect {
          post "#{base_url}/#{user_email.id}/resend_confirmation"
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 1
        expect(flash[:success]).to be_present
      end
    end

    context "not user's user_email" do
      it "does not enqueue a job and sets the flash" do
        log_in(FactoryBot.create(:user_confirmed))
        expect {
          post "#{base_url}/#{user_email.id}/resend_confirmation"
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 0
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end

    context "no user, no email_id" do
      it "does not enqueue a job and sets the flash (and does not break)" do
        expect {
          post "#{base_url}/33333/resend_confirmation"
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 0
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end
  end

  describe "resend_confirmation with rack_attack" do
    include_context :rack_attack

    it "returns 429 after exceeding the limit" do
      throttled = rack_attack_throttled_response(limit: 5) do
        post "#{base_url}/123/resend_confirmation"
        response
      end
      expect(throttled).to have_http_status(:too_many_requests)
    end
  end

  describe "confirm" do
    context "user's user email" do
      before do
        log_in(user)
        expect(user_email.confirmed?).to be_falsey
      end

      context "emailed GET" do
        it "renders the interstitial without spending the token" do
          expect {
            get "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
          }.to change(UserJobs::MergeAdditionalEmailJob.jobs, :size).by 0
          expect(response.code).to eq("200")
          expect(response).to render_template("user_emails/confirm")
          expect(Capybara.string(response.body))
            .to have_css("form[action='#{base_url}/#{user_email.id}/confirm'] " \
              "input[name='confirmation_token'][value='#{user_email.confirmation_token}']", visible: :hidden)
          expect(user_email.reload.confirmed?).to be_falsey
          expect(flash).to be_blank
        end
      end

      context "unconfirmed" do
        it "confirms and enqueues merge job" do
          expect {
            post "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
          }.to change(UserJobs::MergeAdditionalEmailJob.jobs, :size).by 1
          user_email.reload
          expect(user_email.confirmed?).to be_truthy
          expect(flash[:success]).to be_present
        end
      end
      context "confirmed" do
        it "sets flash info and does not add job" do
          user_email.confirm(user_email.confirmation_token)
          expect {
            post "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: "sometoken-or-something"}
          }.to change(UserJobs::MergeAdditionalEmailJob.jobs, :size).by 0
          expect(flash[:notice]).to be_present
        end
      end
      context "incorrect token" do
        it "sets flash error and does not add job" do
          expect {
            post "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: "somethingelse-"}
          }.to change(UserJobs::MergeAdditionalEmailJob.jobs, :size).by 0
          expect(flash[:error]).to be_present
        end
      end
    end

    context "not user's user_email" do
      it "does not enqueue a job and sets the flash" do
        log_in(FactoryBot.create(:user_confirmed))
        expect {
          post "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 0
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end

    context "signed out, from the emailed link" do
      it "goes to sign in with the account's email filled in, and comes back" do
        get "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
        expect(response).to redirect_to(new_session_path(email: user.email))
        expect(flash[:notice]).to match(/Sign in to add #{user_email.email}/)
        expect(session[:return_to]).to eq "#{base_url}/#{user_email.id}/confirm?confirmation_token=#{user_email.confirmation_token}"
      end

      # Ids are sequential, so the token is what proves the link came from the email
      it "doesn't reveal the account's email for a wrong token" do
        get "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: "wrong"}
        expect(response.location).not_to include(CGI.escape(user.email))
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end

    context "no user, no email_id" do
      it "does not enqueue a job, and sends them to sign in" do
        expect {
          post "#{base_url}/#{user_email.id}/confirm", params: {confirmation_token: user_email.confirmation_token}
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 0
        expect(response).to redirect_to(new_session_path(email: user.email))
        expect(user_email.reload.confirmed?).to be_falsey
      end
    end
  end

  describe "destroy" do
    context "user's user email" do
      let(:user) { FactoryBot.create(:user_confirmed) }
      let(:user_email_primary) { user.user_emails.first }
      let!(:user_email1) { FactoryBot.create(:user_email, user: user, confirmation_token: "sometoken") }
      before { log_in(user) }
      context "unconfirmed" do
        it "deletes the email" do
          expect(user_email1.confirmed?).to be_falsey
          expect(user.user_emails.count).to eq 2
          delete "#{base_url}/#{user_email1.id}"
          expect(UserEmail.where(id: user_email1.id)).to_not be_present
          expect(flash[:success]).to be_present
        end
      end
      context "only email, not confirmed" do
        it "sets flash info and does not delete the email" do
          expect(user_email1.confirmed?).to be_falsey
          user_email_primary.destroy
          user.reload
          expect(user.user_emails.count).to eq 1
          expect(user.user_emails.confirmed.count).to eq 0
          expect {
            delete "#{base_url}/#{user.user_emails.first.id}"
          }.to_not change(UserEmail, :count)
          user.reload
          expect(user.user_emails.confirmed.count).to eq 0
          expect(user.user_emails.count).to eq 1
          expect(flash[:notice]).to be_present
        end
      end
      context "multiple confirmed" do
        let!(:user_email1) { FactoryBot.create(:user_email, user: user, confirmation_token: nil) }
        it "permits deleting" do
          user.reload
          user_email1.reload
          expect(user.user_emails.count).to eq 2
          expect(user.user_emails.confirmed.count).to eq 2
          expect(user_email1.primary?).to be_falsey
          expect(user_email_primary.primary?).to be_truthy
          expect {
            delete "#{base_url}/#{user_email1.id}"
          }.to change(UserEmail, :count).by(-1)
          expect(flash[:success]).to be_present
          expect(UserEmail.where(id: user_email1.id)).to_not be_present
          user.reload
          user_email_primary.reload
          expect(user.user_emails.confirmed.count).to eq 1
          expect(user_email_primary.primary?).to be_truthy
        end
        context "delete primary" do
          it "sets flash info and does not delete the email" do
            expect(user_email1.confirmed?).to be_truthy
            expect(user.user_emails.confirmed.count).to eq 2
            expect {
              delete "#{base_url}/#{user_email_primary.id}"
            }.to_not change(UserEmail, :count)
            expect(flash[:notice]).to be_present
            user.reload
            user_email_primary.reload
            expect(user_email_primary).to be_present
            expect(user.user_emails.confirmed.count).to eq 2
          end
        end
      end
    end

    context "not user's user_email" do
      it "does not delete the email and sets an error flash" do
        log_in(FactoryBot.create(:user_confirmed))
        expect {
          delete "#{base_url}/#{user_email.id}"
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 0
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end

    context "no user, no email_id" do
      it "does not delete the email and sets an error flash" do
        expect {
          delete "#{base_url}/#{user_email.id}"
        }.to change(EmailJobs::AdditionalEmailConfirmationJob.jobs, :size).by 0
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end
  end

  describe "make_primary" do
    context "user's user email" do
      before do
        log_in(user)
      end
      context "unconfirmed" do
        it "does not make primary" do
          post "#{base_url}/#{user_email.id}/make_primary"
          user_email.reload
          expect(user_email.primary?).to be_falsey
          expect(user_email.confirmed?).to be_falsey
          expect(flash[:notice]).to be_present
        end
      end
      context "confirmed" do
        it "sets flash success and makes primary" do
          user_email.confirm(user_email.confirmation_token)
          expect(user.user_emails.confirmed.count).to eq 2
          post "#{base_url}/#{user_email.id}/make_primary"
          user_email.reload
          user.reload
          expect(user_email.primary?).to be_truthy
          expect(user_email.confirmed?).to be_truthy
          expect(user.email).to eq user_email.email
          expect(flash[:success]).to be_present
        end
      end
      context "confirmed and primary" do
        it "user_email remains primary" do
          user_email.confirm(user_email.confirmation_token)
          user_email.make_primary
          post "#{base_url}/#{user_email.id}/make_primary"
          user_email.reload
          expect(user_email.primary?).to be_truthy
        end
      end
    end

    context "not user's user_email" do
      it "does not enqueue a job and sets the flash" do
        log_in(FactoryBot.create(:user_confirmed))
        post "#{base_url}/#{user_email.id}/make_primary"
        user_email.reload
        expect(user_email.primary?).to be_falsey
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end

    context "no user, no email_id" do
      it "does not enqueue a job and sets the flash (and does not break)" do
        post "#{base_url}/#{user_email.id}/make_primary"
        user_email.reload
        expect(user_email.primary?).to be_falsey
        expect(flash[:error]).to match(/signed in with primary email/)
      end
    end
  end
end
