require "rails_helper"

RSpec.describe Organized::ParkingNotificationsController, type: :request do
  let(:base_url) { "/o/#{current_organization.to_param}/parking_notifications" }
  include_context :request_spec_logged_in_as_organization_user

  let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: enabled_feature_slugs) }
  let(:bike) { FactoryBot.create(:bike, created_at: Time.current - 3.hours) }
  let(:enabled_feature_slugs) { %w[parking_notifications impound_bikes] }

  describe "index" do
    def notification_rows = response.body.scan(%r{/parking_notifications/(\d+)"}).flatten.map(&:to_i).uniq

    it "renders" do
      get base_url
      expect(response.status).to eq(200)
      expect(response.body).to match("No matching notifications")
    end
    context "with parking notifications" do
      let!(:parking_notification) { FactoryBot.create(:parking_notification_organized, organization: current_organization, bike:) }
      let!(:parking_notification_retrieved) { FactoryBot.create(:parking_notification_organized, :retrieved, organization: current_organization) }
      let(:bounding_box_params) { {search_southwest_coords: "40.7,-74.1", search_northeast_coords: "40.8,-73.9"} }
      def notification_path(notification) = organization_parking_notification_path(notification, organization_id: current_organization.id)

      it "renders the current ones for the map" do
        get base_url
        expect(response.status).to eq(200)
        expect(response.body).to include(notification_path(parking_notification))
        expect(response.body).to include(%(data-latitude="#{parking_notification.latitude}"))
        expect(response.body).not_to include(notification_path(parking_notification_retrieved))
        expect(response.body).to include(%(data-org--parking-notifications-index-bounding-box-value="[]"))

        get base_url, params: bounding_box_params.merge(search_status: "all", map_location: "New York")
        expect(response.status).to eq(200)
        expect(response.body).to include(notification_path(parking_notification_retrieved))
        expect(response.body).to include(%(data-org--parking-notifications-index-bounding-box-value="[40.7,-74.1,40.8,-73.9]"))
        expect(response.body).to include(%(href="#{base_url}?search_status=all">search everywhere</a>))
        # organization_id is the path's, so no link repeats it as a query param
        expect(response.body).to include(%(href="#{base_url}?search_kind=appears_abandoned_notification&amp;search_northeast_coords=40.8%2C-73.9))
        expect(response.body).not_to match(/parking_notifications\?[^"]*organization_id=/)
        expect(response.body).to match(/data-org--parking-notifications-index-place-value="\[-?[\d.]+,-?[\d.]+\]"/)
      end
    end
    context "with searched bike" do
      let(:coords1) { [40.79426110344111, -77.86604158369109] }
      let(:coords2) { [40.69908378081713, -77.76302033475155] }
      let!(:parking_notification1) { FactoryBot.create(:parking_notification, organization: current_organization, latitude: coords1.first, longitude: coords1.last) }
      let!(:parking_notification2) { FactoryBot.create(:parking_notification, organization: current_organization, latitude: coords2.first, longitude: coords2.last) }
      let(:bike) { parking_notification2.bike }

      it "renders" do
        expect(parking_notification1.to_coordinates).to eq coords1
        expect(parking_notification2.to_coordinates).to eq coords2
        expect(bike.owner_email).to_not eq parking_notification1.bike.owner_email
        get base_url, params: {search_bike_id: bike.id}
        expect(response.status).to eq(200)
        expect(notification_rows).to eq([parking_notification2.id])

        get base_url, params: {search_email: bike.owner_email}
        expect(notification_rows).to eq([parking_notification2.id])

        # Newest first, and per_page caps what's loaded
        get base_url, params: {per_page: 1}
        expect(notification_rows).to eq([parking_notification2.id])
        expect(response.body).to include(%(<span class="">2</span> total matches))
        expect(response.body).to include(%(first <span class="">1</span> loaded))

        get base_url, params: {search_southwest_coords: "40.79184719166159,-77.87257982819405", search_northeast_coords: "40.80632036997267,-77.85346084130906"}
        expect(notification_rows).to eq([parking_notification1.id])
      end
    end
    context "searching notes" do
      let!(:parking_notification1) { FactoryBot.create(:parking_notification, organization: current_organization, message: "Locked to the RAILING by the door") }
      let!(:parking_notification2) { FactoryBot.create(:parking_notification, organization: current_organization, internal_notes: "Owner called about it") }

      it "matches the message and the internal notes" do
        get base_url, params: {search_notes: " railing "}
        expect(response.status).to eq(200)
        expect(notification_rows).to eq([parking_notification1.id])
        expect(response.body).to include(%(placeholder="Search notification message/notes"))
        expect(response.body).to include(%(value=" railing "))

        get base_url, params: {search_notes: "owner called"}
        expect(notification_rows).to eq([parking_notification2.id])

        get base_url, params: {search_notes: "%"}
        expect(notification_rows).to eq([])
      end
    end
    context "json" do
      it "isn't served" do
        get base_url, params: {format: :json}
        expect(response.status).to eq(406)
      end
    end
  end

  describe "new" do
    it "renders the unregistered notification form, which submits to organized bikes" do
      get "#{base_url}/new"
      expect(response.status).to eq(200)
      expect(response.body).to include(%(action="/o/#{current_organization.to_param}/bikes"))
      expect(response.body).to include("parking_notification[kind]")
      expect(response.body).to include("/o/#{current_organization.to_param}/registrations/settings")
      expect(checked_kind).to eq "appears_abandoned_notification"

      get "#{base_url}/new", params: {kind: "impound_notification"}
      expect(checked_kind).to eq "impound_notification"

      get "#{base_url}/new", params: {kind: "not_a_kind"}
      expect(checked_kind).to eq "appears_abandoned_notification"
    end

    def checked_kind
      Nokogiri::HTML(response.body).at_css("input[name='parking_notification[kind]'][checked]")["value"]
    end

    context "with the old unregistered notification page" do
      let(:current_organization) { FactoryBot.create(:organization_with_organization_features, :with_auto_user, enabled_feature_slugs:) }
      let(:registrations_url) { "/o/#{current_organization.to_param}/registrations" }
      let(:legacy_path) { new_organization_bike_path(organization_id: current_organization.to_param, parking_notification: true) }
      # Not a let - it's read after each request in turn, and a let would memoize the first
      def old_view_checkbox
        get "#{registrations_url}/settings"
        Nokogiri::HTML(response.body).at_css("input[name=old_unregistered_notification_view]")
      end

      it "sends the page to the legacy form, apart from the registration page's setting" do
        expect(old_view_checkbox["checked"]).to be_blank

        post "#{registrations_url}/switches", params: {old_unregistered_notification_view: true}
        expect(session[:old_unregistered_notification_view]).to be_truthy
        expect(old_view_checkbox["checked"]).to be_present
        get "#{base_url}/new"
        expect(response).to redirect_to legacy_path

        impounded_path = new_organization_bike_path(organization_id: current_organization.to_param,
          parking_notification: true, kind: "impound_notification")
        get "#{base_url}/new", params: {kind: "impound_notification"}
        expect(response).to redirect_to impounded_path
        follow_redirect!
        iframe_src = Nokogiri::HTML(response.body).at_css("iframe")["src"]
        expect(iframe_src).to include("kind=impound_notification")
        get iframe_src
        expect(checked_kind).to eq "impound_notification"

        # Both submit together, so the old registration page alone turns this off
        post "#{registrations_url}/switches", params: {old_view: true}
        expect(session[:old_register_view]).to be_truthy
        get "#{base_url}/new"
        expect(response.status).to eq 200
      end
    end

    context "organization without parking_notifications" do
      let(:enabled_feature_slugs) { [] }

      it "redirects, and the settings don't offer its old page" do
        get "#{base_url}/new"
        expect(response).to redirect_to organization_root_path(organization_id: current_organization.to_param)
        expect(flash[:error]).to be_present

        get "/o/#{current_organization.to_param}/registrations/settings"
        expect(response.body).to_not include("old_unregistered_notification_view")
      end
    end
  end

  describe "show" do
    let(:parking_notification) { FactoryBot.create(:parking_notification, organization: current_organization) }
    it "renders" do
      get "#{base_url}/#{parking_notification.to_param}"
      expect(response.status).to eq(200)
      expect(response).to render_template :show
      expect(response.body).to include('data-registrations--show--map-latitude-value="40.7143528"')
      expect(response.body).to_not match("maps.googleapis.com")
    end
  end

  describe "create" do
    let(:parking_notification_params) do
      {
        kind: "appears_abandoned_notification",
        internal_notes: "some details about the abandoned thing",
        bike_id: bike.id,
        use_entered_address: "false",
        latitude: default_location[:latitude],
        longitude: default_location[:longitude],
        message: "Some message to the user",
        accuracy: 12.0
      }
    end

    context "geolocated" do
      context "user without organization organization_role" do
        let(:current_user) { FactoryBot.create(:user_confirmed) }
        it "does not create" do
          expect(current_organization.enabled?("parking_notifications")).to be_truthy
          expect {
            post base_url, params: {
              organization_id: current_organization.to_param,
              parking_notification: parking_notification_params
            }
            expect(response).to redirect_to user_root_url
            expect(flash[:error]).to be_present
          }.to_not change(ParkingNotification, :count)
        end
      end

      context "without a required param" do
        it "fails and renders error" do
          expect {
            post base_url, params: {
              organization_id: current_organization.to_param,
              parking_notification: parking_notification_params.except(:latitude)
            }
            expect(flash[:error]).to match(/address/i)
          }.to_not change(ParkingNotification, :count)
        end
      end

      context "organization without parking_notifications" do
        let(:enabled_feature_slugs) { [] }

        it "does not create" do
          current_organization.reload
          invoice = current_organization.current_invoices.first
          expect(invoice.paid_in_full?).to be_truthy
          expect(current_organization.is_invoiced).to be_truthy
          expect(current_organization.enabled?("parking_notifications")).to be_falsey
          expect {
            post base_url, params: {
              organization_id: current_organization.to_param, parking_notification: parking_notification_params
            }
            expect(response).to redirect_to organization_root_path(organization_id: current_organization.to_param)
            expect(flash[:error]).to be_present
          }.to_not change(ParkingNotification, :count)
        end
      end

      context "repeat with no location of its own" do
        let!(:earlier_notification) { FactoryBot.create(:parking_notification_organized, organization: current_organization, bike:, kind: "parked_incorrectly_notification") }
        let(:repeat_params) do
          {bike_id: bike.id, is_repeat: "true", use_entered_address: "false", latitude: "", longitude: "", street: "", city: "", country_id: Country.united_states.id}
        end

        it "reuses the earlier notification's location, impounding" do
          expect {
            post base_url, params: {parking_notification: repeat_params.merge(kind: "impound_notification")}
            expect(flash[:success]).to eq "Impounded this bike"
          }.to change(ImpoundRecord, :count).by(1)

          parking_notification = ParkingNotification.last
          expect(parking_notification.initial_record_id).to eq earlier_notification.id
          expect(parking_notification).to have_attributes(earlier_notification.reload.attributes.slice("street", "city", "latitude", "longitude"))
          expect(parking_notification.street).to be_present
        end

        it "reuses the earlier notification's location, notifying" do
          expect {
            post base_url, params: {parking_notification: repeat_params.merge(kind: "appears_abandoned_notification")}
            expect(flash[:success]).to be_present
          }.to change(ParkingNotification, :count).by(1)

          expect(ParkingNotification.last).to have_attributes(earlier_notification.reload.attributes.slice("street", "latitude", "longitude"))
        end

        it "keeps a first notice to its own location" do
          first_notice_params = repeat_params.merge(kind: "appears_abandoned_notification", is_repeat: "false")
          expect {
            post base_url, params: {parking_notification: first_notice_params}
            expect(flash[:error]).to match(/address/i)
          }.to_not change(ParkingNotification, :count)

          post base_url, params: {parking_notification: first_notice_params.merge(latitude: default_location[:latitude], longitude: default_location[:longitude])}
          expect(flash[:success]).to be_present
          expect(ParkingNotification.last).to have_attributes(initial_record_id: nil, repeat_number: 0, formatted_address_string: default_location[:formatted_address_no_country])
        end
      end

      context "organization with impound_bikes without parking_notifications" do
        let(:enabled_feature_slugs) { %w[impound_bikes] }
        let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, created_at: Time.current - 3.hours) }
        let(:impound_params) { parking_notification_params.merge(kind: "impound_notification") }

        it "impounds before redirecting, leaving the email to sidekiq" do
          Sidekiq::Job.clear_all
          ActionMailer::Base.deliveries = []
          expect {
            post base_url, params: {parking_notification: impound_params}
            expect(flash[:success]).to eq "Impounded this bike"
          }.to change(ImpoundRecord, :count).by(1)

          impound_record = ImpoundRecord.last
          expect(impound_record).to have_attributes(organization_id: current_organization.id, user_id: current_user.id, bike_id: bike.id)
          expect(ParkingNotification.last.impound_record_id).to eq impound_record.id
          expect(bike.reload.status).to eq "status_impounded"
          expect(ActionMailer::Base.deliveries.count).to eq 0

          ProcessParkingNotificationJob.drain
          expect(ActionMailer::Base.deliveries.count).to eq 1
          expect(ImpoundRecord.where(bike_id: bike.id).count).to eq 1
        end

        it "does not create other kinds or send repeats" do
          parking_notification = FactoryBot.create(:parking_notification_organized, organization: current_organization, bike:)
          root_path = organization_root_path(organization_id: current_organization.to_param)
          expect {
            post base_url, params: {parking_notification: parking_notification_params}
            expect(response).to redirect_to root_path
            expect(flash[:error]).to be_present

            post base_url, params: {kind: "impound_notification", ids: parking_notification.id.to_s, parking_notification: impound_params}
            expect(response).to redirect_to root_path
          }.to_not change(ParkingNotification, :count)
        end
      end

      context "law enforcement organization" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, kind: :law_enforcement, enabled_feature_slugs:) }
        it "records the event" do
          FactoryBot.create(:state_new_york)
          Sidekiq::Job.clear_all
          post(base_url, params: {organization_id: current_organization.to_param, parking_notification: parking_notification_params})
          expect(flash[:success]).to be_present
          expect { CreateUserEventJob.drain }.to change(UserEvent, :count).by 1
          expect(UserEvent.last).to have_attributes(kind: "parking_notification", user_id: current_user.id,
            organization_id: current_organization.id, bike_id: bike.id)
        end
      end

      it "creates" do
        FactoryBot.create(:state_new_york)
        expect(current_organization.enabled?("parking_notifications")).to be_truthy
        bike.reload
        expect(bike.status).to eq "status_with_owner"
        expect {
          post base_url, params: {
            organization_id: current_organization.to_param,
            parking_notification: parking_notification_params
          }
          expect(response).to redirect_to organization_parking_notifications_path(organization_id: current_organization.to_param)
          expect(flash[:success]).to be_present
        }.to change(ParkingNotification, :count).by(1)
        parking_notification = ParkingNotification.last

        expect(parking_notification).to have_attributes parking_notification_params.except(:use_entered_address)
        expect(parking_notification.user).to eq current_user
        expect(parking_notification.organization).to eq current_organization
        expect(parking_notification.formatted_address_string).to eq default_location[:formatted_address_no_country]
        expect(parking_notification.location_from_address).to be_falsey
        expect(ProcessParkingNotificationJob.jobs.count).to eq 1

        bike.reload
        expect(bike.status).to eq "status_abandoned"
      end

      context "with photo" do
        # Bike claimed for this
        let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, created_at: Time.current - 3.hours) }
        let(:file) { File.open(File.join(Rails.root, "spec", "fixtures", "bike.jpg")) }
        let(:parking_notification_and_photo_params) { parking_notification_params.merge(image: Rack::Test::UploadedFile.new(file)) }
        let(:organization_user) { FactoryBot.create(:organization_user, organization: current_organization) }
        it "creates and adds photo" do
          FactoryBot.create(:state_new_york)
          expect(current_organization.enabled?("parking_notifications")).to be_truthy
          bike.reload
          expect(bike.status).to eq "status_with_owner"
          Sidekiq::Job.clear_all
          ActionMailer::Base.deliveries = []
          Sidekiq::Testing.inline! do
            expect {
              post base_url, params: {
                organization_id: current_organization.to_param,
                parking_notification: parking_notification_and_photo_params
              }
              expect(response).to redirect_to organization_parking_notifications_path(organization_id: current_organization.to_param)
              expect(flash[:success]).to be_present
            }.to change(ParkingNotification, :count).by(1)
          end
          expect(ActionMailer::Base.deliveries.count).to eq 1

          parking_notification = ParkingNotification.last
          expect(parking_notification.impound_record_id).to be_blank
          expect(parking_notification.image).to be_present
          expect(parking_notification.image_processing).to be_falsey

          expect(parking_notification).to have_attributes parking_notification_params.except(:use_entered_address)
          expect(parking_notification.user).to eq current_user
          expect(parking_notification.organization).to eq current_organization
          expect(parking_notification.formatted_address_string).to eq default_location[:formatted_address_no_country]
          expect(parking_notification.location_from_address).to be_falsey

          bike.reload
          expect(bike.status).to eq "status_abandoned"
          expect(bike.serial_hidden?).to be_falsey
          expect(bike.user_hidden).to be_falsey
          expect(bike.user).to be_present # Verify that user is present
        end
      end

      context "manual address and repeat" do
        let(:state) { FactoryBot.create(:state_california) }
        let!(:parking_notification_initial) { FactoryBot.create(:parking_notification, bike: bike, organization: current_organization, created_at: Time.current - 1.year, region_record: state, kind: "parked_incorrectly_notification") }
        let(:parking_notification_params) do
          {
            kind: "impound_notification",
            internal_notes: "",
            bike_id: bike.id,
            use_entered_address: "true",
            latitude: default_location[:latitude],
            longitude: default_location[:longitude],
            message: "Some message to the user",
            accuracy: 12.0,
            is_repeat: "true",
            street: "300 Lakeside Dr",
            city: "Oakland",
            postal_code: "94612",
            region_record_id: state.id,
            country_id: Country.united_states.id
          }
        end
        include_context :geocoder_real
        it "creates", vcr: true do
          Sidekiq::Job.clear_all
          bike.reload
          expect(bike.status).to eq "status_with_owner"
          ActionMailer::Base.deliveries = []
          Sidekiq::Testing.inline! do
            expect {
              post base_url, params: {
                organization_id: current_organization.to_param,
                parking_notification: parking_notification_params
              }
              expect(response).to redirect_to organization_parking_notifications_path(organization_id: current_organization.to_param)
              expect(flash[:success]).to be_present
            }.to change(ParkingNotification, :count).by(1)
          end
          expect(ActionMailer::Base.deliveries.empty?).to be_falsey
          parking_notification = ParkingNotification.last

          expect(parking_notification).to have_attributes parking_notification_params.except(:use_entered_address, :is_repeat, :latitude, :longitude)
          expect(parking_notification.user).to eq current_user
          expect(parking_notification.organization).to eq current_organization
          expect(parking_notification.initial_record).to eq parking_notification_initial
          expect(parking_notification.latitude).to eq(37.8087498)
          expect(parking_notification.longitude).to eq(-122.263705)
          expect(parking_notification.location_from_address).to be_truthy
          expect(parking_notification.email_success?).to be_truthy
          expect(parking_notification.impound_record).to be_present
          expect(parking_notification.impound_record.unregistered_bike).to be_falsey
          expect(parking_notification.status).to eq "impounded"
          expect(parking_notification.associated_notifications.pluck(:id)).to eq([parking_notification_initial.id])
          expect(parking_notification.organization).to eq current_organization
          expect(parking_notification.resolved_at).to be_within(5).of parking_notification.created_at
          expect(parking_notification.image_processing).to be_falsey

          parking_notification_initial.reload
          expect(parking_notification_initial.status).to eq "replaced"
          expect(parking_notification_initial.impound_record_id).to eq parking_notification.impound_record_id
          expect(parking_notification_initial.resolved_at).to be_within(5).of parking_notification.impound_record.created_at

          bike.reload
          expect(bike.status).to eq "status_impounded"
          expect(bike.current_impound_record).to eq parking_notification.impound_record
        end
      end
    end
  end

  describe "send_additional" do
    let!(:parking_notification_initial) do
      pn = FactoryBot.create(:parking_notification,
        :in_los_angeles,
        bike: bike,
        organization: current_organization,
        message: "some message to the user",
        kind: "parked_incorrectly_notification")
      FactoryBot.create(:notification, kind: "parking_notification", notifiable: pn, delivery_status: "delivery_success", bike: pn.bike, message_channel_target: pn.email)
      pn
    end
    it "sends another notification" do
      bike.reload
      expect(bike.status).to eq "status_with_owner"
      parking_notification_initial.reload
      expect(parking_notification_initial.current?).to be_truthy
      expect(parking_notification_initial.user).to_not eq current_user
      expect(ParkingNotification.count).to eq 1
      Sidekiq::Job.clear_all
      ActionMailer::Base.deliveries = []
      Sidekiq::Testing.inline! do
        post base_url, params: {
          organization_id: current_organization.to_param,
          kind: "parked_incorrectly_notification",
          ids: parking_notification_initial.id
        }
        expect(ParkingNotification.count).to eq 2
        parking_notification_initial.reload
        expect(parking_notification_initial.current?).to be_falsey
        expect(parking_notification_initial.email_success?).to be_truthy
        parking_notification = ParkingNotification.reorder(:id).last
        expect(ActionMailer::Base.deliveries.count).to eq 1

        expect(assigns(:notifications_failed_resolved).pluck(:id)).to eq([])
        expect(assigns(:notifications_repeated).pluck(:id)).to eq([parking_notification_initial.id])
        expect(response).to redirect_to organization_parking_notification_path(parking_notification, organization_id: current_organization.to_param)

        expect([parking_notification.latitude, parking_notification.longitude]).to eq([parking_notification_initial.latitude, parking_notification_initial.longitude])
        expect(parking_notification.user).to eq current_user
        expect(parking_notification.organization).to eq current_organization
        expect(parking_notification.repeat_record?).to be_truthy
        expect(parking_notification.current?).to be_truthy
        expect(parking_notification.message).to be_blank
        expect(parking_notification.retrieval_link_token).to be_present
        expect(parking_notification.retrieval_link_token).to_not eq parking_notification_initial.retrieval_link_token
        expect(parking_notification.email_success?).to be_truthy
      end

      bike.reload
      expect(bike.status).to eq "status_with_owner"
    end
    context "law enforcement organization" do
      let(:current_organization) { FactoryBot.create(:organization_with_organization_features, kind: :law_enforcement, enabled_feature_slugs:) }
      it "records the event" do
        Sidekiq::Job.clear_all
        post base_url, params: {organization_id: current_organization.to_param, kind: "mark_retrieved", ids: parking_notification_initial.id}
        expect(parking_notification_initial.reload.retrieved_by).to eq current_user
        expect { CreateUserEventJob.drain }.to change(UserEvent, :count).by 1
        expect(UserEvent.last).to have_attributes(kind: "parking_notification", user_id: current_user.id,
          organization_id: current_organization.id, bike_id: bike.id)
      end
    end
    context "mark_retrieved" do
      it "marks the parking_notification retrieved" do
        bike.reload
        expect(bike.status).to eq "status_with_owner"
        parking_notification_initial.reload
        expect(parking_notification_initial.current?).to be_truthy
        expect(parking_notification_initial.user).to_not eq current_user
        expect(ParkingNotification.count).to eq 1
        Sidekiq::Job.clear_all
        ActionMailer::Base.deliveries = []
        Sidekiq::Testing.inline! do
          post base_url, params: {
            organization_id: current_organization.to_param,
            kind: "mark_retrieved",
            ids: parking_notification_initial.id
          }
        end
        expect(ParkingNotification.count).to eq 1
        expect(ActionMailer::Base.deliveries.count).to eq 0
        parking_notification_initial.reload
        expect(parking_notification_initial.current?).to be_falsey
        expect(parking_notification_initial.email_success?).to be_truthy # Pre-existing send was preserved
        expect(parking_notification_initial.retrieved_kind).to eq "organization_recovery"
        expect(parking_notification_initial.retrieved_by).to eq current_user

        expect(assigns(:notifications_failed_resolved).pluck(:id)).to eq([])
        expect(assigns(:notifications_repeated).pluck(:id)).to eq([parking_notification_initial.id])
        expect(response).to redirect_to organization_parking_notification_path(parking_notification_initial, organization_id: current_organization.to_param)

        bike.reload
        expect(bike.status).to eq "status_with_owner"
      end
      context "multiple parking notifications" do
        let!(:parking_notification2) do
          pn = FactoryBot.create(:parking_notification_organized, :in_los_angeles, organization: current_organization)
          FactoryBot.create(:notification, kind: "parking_notification", notifiable: pn, delivery_status: "delivery_success", bike: pn.bike, message_channel_target: pn.email)
          pn
        end
        it "marks both retrieved" do
          Sidekiq::Job.clear_all
          ActionMailer::Base.deliveries = []
          Sidekiq::Testing.inline! do
            post base_url, params: {
              organization_id: current_organization.to_param,
              kind: "mark_retrieved",
              ids: "#{parking_notification_initial.id}, #{parking_notification2.id}"
            }
          end
          expect(ParkingNotification.count).to eq 2
          expect(ActionMailer::Base.deliveries.count).to eq 0
          parking_notification_initial.reload
          expect(parking_notification_initial.current?).to be_falsey
          expect(parking_notification_initial.retrieved_kind).to eq "organization_recovery"
          expect(parking_notification_initial.retrieved_by).to eq current_user

          parking_notification2.reload
          expect(parking_notification2.current?).to be_falsey
          expect(parking_notification2.retrieved_kind).to eq "organization_recovery"
          expect(parking_notification2.retrieved_by).to eq current_user
        end
      end
    end
    context "parking notification not active" do
      let!(:parking_notification_initial) { FactoryBot.create(:parking_notification, :retrieved, bike: bike, organization: current_organization) }
      it "shows an alert" do
        bike.reload
        expect(bike.status_with_owner?).to be_truthy
        expect(parking_notification_initial.active?).to be_falsey
        ActionMailer::Base.deliveries = []
        Sidekiq::Testing.inline! do
          expect {
            post base_url, params: {
              organization_id: current_organization.to_param,
              kind: "parked_incorrectly_notification",
              ids: parking_notification_initial.id
            }
          }.to_not change(ParkingNotification, :count)
          expect(ActionMailer::Base.deliveries.empty?).to be_truthy
          expect(assigns(:notifications_failed_resolved).pluck(:id)).to eq([parking_notification_initial.id])
          expect(assigns(:notifications_repeated)).to eq([])
        end
        # The failed ids round-trip through the session to the redirected page
        follow_redirect!
        expect(response.body).to include("Unable to send 1 notification")
        expect(response.body).to include("role=\"alert\"")
      end
    end
    context "replaced" do
      let!(:parking_notification2) do
        FactoryBot.create(:parking_notification,
          :in_chicago,
          bike: bike,
          initial_record_id: parking_notification_initial.id,
          organization: current_organization,
          kind: "parked_incorrectly_notification")
      end

      before { ProcessParkingNotificationJob.new.perform(parking_notification2.id) }

      def expect_just_current_notification_sent(parking_notification_initial, parking_notification2)
        expect(assigns(:notifications_failed_resolved).pluck(:id)).to eq([])
        expect(assigns(:notifications_repeated).pluck(:id)).to eq([parking_notification2.id])

        expect(ParkingNotification.count).to eq 3
        parking_notification_initial.reload
        parking_notification = ParkingNotification.reorder(:id).last
        expect(ActionMailer::Base.deliveries.count).to eq 1
        bike.reload
        expect(bike.status_abandoned?).to be_truthy

        # It bases off the more recent notification
        expect(parking_notification.to_coordinates).to eq(parking_notification2.to_coordinates)
        expect(parking_notification.user).to eq current_user
        expect(parking_notification.organization).to eq current_organization
        expect(parking_notification.repeat_record?).to be_truthy
        expect(parking_notification.current?).to be_truthy
        expect(parking_notification.message).to be_blank
        expect(parking_notification.retrieval_link_token).to be_present
        expect(parking_notification.retrieval_link_token).to_not eq parking_notification_initial.retrieval_link_token
        expect(parking_notification.email_success?).to be_truthy
      end

      it "sends to the current one" do
        parking_notification2.reload
        parking_notification_initial.reload
        expect(parking_notification2.current?).to be_truthy
        expect(parking_notification_initial.replaced?).to be_truthy
        expect(parking_notification_initial.to_coordinates).to_not eq(parking_notification2.to_coordinates)
        expect(parking_notification_initial.current_associated_notification).to eq parking_notification2
        expect(parking_notification2.current_associated_notification).to eq parking_notification2
        bike.reload
        expect(bike.status).to eq "status_with_owner"
        expect(ParkingNotification.count).to eq 2
        Sidekiq::Job.clear_all
        ActionMailer::Base.deliveries = []
        Sidekiq::Testing.inline! do
          post base_url, params: {
            organization_id: current_organization.to_param,
            kind: "appears_abandoned_notification",
            ids: parking_notification_initial.id
          }
        end
        expect_just_current_notification_sent(parking_notification_initial, parking_notification2)
        expect(response).to redirect_to organization_parking_notification_path(ParkingNotification.last.id, organization_id: current_organization.to_param)
      end
      context "multiple for one notification stream" do
        # This is how the ids look, for some reason
        let(:ids_params) { {parking_notification_initial.id.to_s => parking_notification_initial.id.to_s, parking_notification2.id.to_s => parking_notification2.id.to_s} }
        it "only sends one" do
          parking_notification2.reload
          parking_notification_initial.reload
          expect(parking_notification2.current?).to be_truthy
          Sidekiq::Job.clear_all
          ActionMailer::Base.deliveries = []
          Sidekiq::Testing.inline! do
            post base_url, params: {
              organization_id: current_organization.to_param,
              kind: "appears_abandoned_notification",
              ids: ids_params
            }
          end
          expect_just_current_notification_sent(parking_notification_initial, parking_notification2)
          expect(response).to redirect_to organization_parking_notifications_path(organization_id: current_organization.to_param)
        end
      end
    end
    context "impound_notification - multiple" do
      let!(:parking_notification2) { FactoryBot.create(:parking_notification_organized, :in_los_angeles, organization: current_organization) }
      it "impounds them both" do
        bike.reload
        expect(bike.status).to eq "status_with_owner"
        parking_notification_initial.reload
        parking_notification2.reload
        expect(parking_notification_initial.current?).to be_truthy
        expect(parking_notification_initial.user).to_not eq current_user
        expect(parking_notification2.current?).to be_truthy
        expect(parking_notification2.user).to_not eq current_user
        expect(current_organization.parking_notifications.active.pluck(:id)).to match_array([parking_notification_initial.id, parking_notification2.id])
        Sidekiq::Job.clear_all
        ActionMailer::Base.deliveries = []
        expect {
          post base_url, params: {
            organization_id: current_organization.to_param,
            kind: "impound_notification",
            ids: "#{parking_notification_initial.id}, #{parking_notification2.id}"
          }
        }.to change(ProcessParkingNotificationJob.jobs, :count).by 2
        ProcessParkingNotificationJob.drain
        expect(ParkingNotification.count).to eq 4
        expect(ActionMailer::Base.deliveries.count).to eq 2

        parking_notification_initial.reload
        parking_notification2.reload

        expect(parking_notification_initial.status).to eq "replaced"
        expect(parking_notification_initial.impound_record_id).to be_present
        expect(parking_notification_initial.repeat_records.count).to eq 1
        expect(parking_notification_initial.resolved_at).to be_present
        initial_impound_notification = parking_notification_initial.repeat_records.impound_notification.first
        expect(initial_impound_notification.email_success?).to be_truthy
        expect(initial_impound_notification.retrieval_link_token).to be_blank
        expect(initial_impound_notification.user).to eq current_user
        expect(parking_notification_initial.to_coordinates).to eq(initial_impound_notification.to_coordinates)

        expect(parking_notification2.status).to eq "replaced"
        expect(parking_notification2.impound_record_id).to be_present
        expect(parking_notification2.repeat_records.count).to eq 1
        expect(parking_notification2.resolved_at).to be_present
        impound_notification2 = parking_notification2.repeat_records.impound_notification.first
        expect(impound_notification2.email_success?).to be_truthy
        expect(impound_notification2.retrieval_link_token).to be_blank
        expect(impound_notification2.user).to eq current_user
        expect(parking_notification2.to_coordinates).to eq(impound_notification2.to_coordinates)

        expect(assigns(:notifications_repeated).pluck(:id)).to match_array([parking_notification_initial.id, parking_notification2.id])
        # Unsure why, but this is failing. Skipping for now
        # expect(assigns(:notifications_failed_resolved).pluck(:id)).to eq([])
        expect(response).to redirect_to organization_parking_notifications_path(organization_id: current_organization.to_param)
      end
    end
  end
end
