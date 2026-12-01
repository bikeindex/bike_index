require "rails_helper"

base_url = "/stolen_notifications"
RSpec.describe StolenNotificationsController, type: :request do
  let(:user2) { FactoryBot.create(:user) }
  let!(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, user: user2) }
  let(:stolen_notification_attributes) do
    {
      bike_id: bike.id,
      message: "I saw this bike on the street!",
      reference_url: "https://party.com"
    }
  end

  describe "create" do
    it "fails without user logged in" do
      expect {
        post base_url, params: {stolen_notification: stolen_notification_attributes}
      }.not_to change(StolenNotification, :count)
    end

    describe "user logged in" do
      include_context :request_spec_logged_in_as_user
      let!(:bike) { FactoryBot.create(:stolen_bike, :with_ownership_claimed, user: user2) }

      it "creates a Stolen Notification record" do
        expect(bike.reload.current_ownership.user_id).to eq user2.id
        expect(bike.contact_owner?(current_user)).to be_truthy
        Sidekiq::Job.clear_all
        ActionMailer::Base.deliveries = []
        expect {
          expect {
            post base_url, params: {stolen_notification: stolen_notification_attributes}
            expect(flash[:success]).to be_present
          }.to change(StolenNotification, :count).by(1)
        }.to change(EmailJobs::StolenNotificationJob.jobs, :count).by(1)
        stolen_notification = StolenNotification.last
        expect(stolen_notification.bike).to eq bike
        expect(stolen_notification.sender_id).to eq current_user.id
        expect(stolen_notification.receiver_id).to eq user2.id
        expect(stolen_notification.message).to eq stolen_notification_attributes[:message]
        expect(stolen_notification.reference_url).to eq stolen_notification_attributes[:reference_url]
        expect(stolen_notification.kind).to eq "stolen_permitted"

        EmailJobs::StolenNotificationJob.drain
        expect(ActionMailer::Base.deliveries.count).to eq 1
        mail = ActionMailer::Base.deliveries.last
        expect(mail.subject).to eq("Stolen bike contact")
      end
      context "law enforcement organization" do
        let(:organization) { FactoryBot.create(:organization, kind: :law_enforcement) }
        let(:current_user) { FactoryBot.create(:organization_user, organization:) }
        it "records the event" do
          Sidekiq::Job.clear_all
          post(base_url, params: {stolen_notification: stolen_notification_attributes})
          expect(flash[:success]).to be_present
          expect { CreateUserEventJob.drain }.to change(UserEvent, :count).by 1
          expect(UserEvent.last).to have_attributes(kind: "stolen_notification", user_id: current_user.id,
            organization_id: organization.id, bike_id: bike.id)
        end

        context "user isn't a member" do
          let(:current_user) { FactoryBot.create(:user_confirmed) }
          it "doesn't record" do
            Sidekiq::Job.clear_all
            post(base_url, params: {organization_id: organization.id, stolen_notification: stolen_notification_attributes})
            expect(flash[:success]).to be_present
            expect(CreateUserEventJob.jobs.count).to eq 0
          end
        end
      end
      context "unstolen notification direct" do
        let(:owner_email) { "example@bikeindex.org" }
        let(:organization_unstolen) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: %w[unstolen_notifications]) }
        let(:current_user) { FactoryBot.create(:organization_user, organization: organization_unstolen) }
        let(:organization) { FactoryBot.create(:organization, direct_unclaimed_notifications: true) }
        let!(:bike) { FactoryBot.create(:bike_organized, creation_organization: organization, owner_email: owner_email) }
        it "creates and sends" do
          expect(bike.reload.current_ownership.claimed?).to be_falsey
          expect(bike.current_ownership.organization_direct_unclaimed_notifications?).to be_truthy
          expect(bike.owner_email).to eq owner_email
          expect(bike.contact_owner?).to be false
          expect(bike.contact_owner?(current_user)).to be_truthy
          expect(bike.contact_owner?(current_user)).to be_truthy
          Sidekiq::Job.clear_all
          ActionMailer::Base.deliveries = []
          expect {
            expect {
              post base_url, params: {stolen_notification: stolen_notification_attributes}
              expect(flash[:success]).to be_present
            }.to change(StolenNotification, :count).by(1)
          }.to change(EmailJobs::StolenNotificationJob.jobs, :count).by(1)
          stolen_notification = StolenNotification.last
          expect(stolen_notification.bike).to eq bike
          expect(stolen_notification.sender_id).to eq current_user.id
          expect(stolen_notification.receiver_email).to eq owner_email
          expect(stolen_notification.message).to eq stolen_notification_attributes[:message]
          expect(stolen_notification.reference_url).to eq stolen_notification_attributes[:reference_url]
          expect(stolen_notification.kind).to eq "unstolen_unclaimed_permitted_direct"

          EmailJobs::StolenNotificationJob.drain
          expect(ActionMailer::Base.deliveries.count).to eq 1
          mail = ActionMailer::Base.deliveries.last
          expect(mail.subject).to eq("Stolen bike contact")
          expect(stolen_notification.receiver_email).to eq owner_email
        end
      end
      it "404s a bike_id that isn't an id" do
        expect {
          post base_url, params: {stolen_notification: stolen_notification_attributes.merge(bike_id: "RWLl8_zfhqJ_vHhQSJDsS7tbmX")}
        }.to_not change(StolenNotification, :count)
        expect(response).to have_http_status(:not_found)
      end
      it "redirects to the bike with an error for a blank message" do
        expect {
          post base_url, params: {stolen_notification: stolen_notification_attributes.merge(message: "")}
        }.to_not change(StolenNotification, :count)
        expect(response).to redirect_to(bike_path(bike))
        expect(flash[:error]).to be_present
      end
      context "not permitted notification" do
        let(:bike) { FactoryBot.create(:bike) }
        it "fails to create if the user isn't permitted to send a stolen_notification" do
          expect(bike.contact_owner?(current_user)).to be_falsey
          Sidekiq::Job.clear_all
          ActionMailer::Base.deliveries = []
          expect {
            post base_url, params: {stolen_notification: stolen_notification_attributes}
          }.to_not change(StolenNotification, :count)
          expect(flash[:error]).to be_present
        end
      end
    end
  end
end
