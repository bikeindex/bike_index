require "rails_helper"

RSpec.describe Organized::ManagesController, type: :request do
  let(:base_url) { "/o/#{current_organization.to_param}/manage" }

  context "not signed in" do
    let(:current_organization) { FactoryBot.create(:organization) }

    it "stores return_to and the organization, then redirects to sign in" do
      get base_url
      expect(session[:return_to]).to eq base_url
      expect(session[:passive_organization_id]).to eq current_organization.id
      expect(flash[:notice]).to be_present
      expect(response).to redirect_to(new_session_path)

      follow_redirect!
      expect(session[:passive_organization_id]).to eq current_organization.id
    end

    context "organization has passwordless_users" do
      let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: ["passwordless_users"]) }
      it "redirects to magic link" do
        get base_url
        expect(session[:return_to]).to eq base_url
        expect(session[:passive_organization_id]).to eq current_organization.id
        expect(flash[:notice]).to be_present
        expect(response).to redirect_to(magic_link_session_path)
      end
    end
  end

  context "given an authenticated ambassador" do
    include_context :request_spec_logged_in_as_ambassador

    let(:org_root_path) { organization_root_path(organization_id: current_organization) }
    it "redirects to the organization root" do
      expect(get(base_url)).to redirect_to(org_root_path)
      expect(get("#{base_url}/locations")).to redirect_to(org_root_path)
      expect(put(base_url)).to redirect_to(org_root_path)
      expect(delete(base_url)).to redirect_to(org_root_path)
    end
  end

  context "logged_in_as_organization_user" do
    include_context :request_spec_logged_in_as_organization_user
    describe "index" do
      it "redirects to the organization root path" do
        get base_url
        expect(response).to redirect_to(organization_root_path)
        expect(flash[:error]).to be_present
      end
    end

    describe "locations" do
      it "redirects to the organization root path" do
        get "#{base_url}/locations"
        expect(response).to redirect_to(organization_root_path)
        expect(flash[:error]).to be_present
      end
    end

    describe "standard organization" do
      it "does not destroy" do
        expect {
          delete base_url
        }.to change(Organization, :count).by(0)
        expect(response).to redirect_to(organization_root_path)
        expect(flash[:error]).to be_present
      end
    end
  end

  context "logged_in_as_superuser" do
    include_context :request_spec_logged_in_as_superuser
    let(:current_organization) { FactoryBot.create(:organization) }

    describe "show" do
      it "renders for an organization with no claimed members" do
        expect(current_organization.users).to be_empty
        get base_url
        expect(response.status).to eq(200)
        expect(Capybara.string(response.body)).to have_css("h1", text: "Profile")
        # Rendered from the controller, so the header's content_for has to reach the layout all the same
        expect(Capybara.string(response.body)).to have_title("#{current_organization.short_name} Settings · Profile")
        expect(current_organization.reload.auto_user_id).to be_blank
      end
    end
  end

  context "logged_in_as_organization_admin" do
    include_context :request_spec_logged_in_as_organization_admin
    describe "show" do
      it "renders, sets active organization" do
        get base_url
        expect(response.status).to eq(200)
        expect(response.media_type).to eq "text/html"
        expect(assigns(:current_organization)).to eq current_organization
        expect(assigns(:passive_organization)).to eq current_organization
        expect(session[:passive_organization_id]).to eq current_organization.id
        expect(assigns(:controller_namespace)).to eq "organized"
        expect(assigns(:page_id)).to eq "organized_manage_show"
        expect(Capybara.string(response.body)).to have_css("label code", text: current_organization.reload.auto_user.email)
        expect(response.body).to include 'name="organization[send_self_registration_email]"'
        expect(response.body).to include "owner email of #{current_organization.auto_user.email}"
        expect(response.body).not_to include "This includes unregistered notifications"
        # Without a location, it asks for one
        expect(Capybara.string(response.body))
          .to have_css("input[name='organization[locations_attributes][0][address_record_attributes][city]']")
        expect(Capybara.string(response.body)).to have_css("input[name='organization[name]']:not([disabled])")
        expect(Capybara.string(response.body)).to have_css("select[name='organization[kind]']:not([disabled])")
      end

      context "created more than a month ago" do
        before { current_organization.update_column :created_at, 5.weeks.ago }

        it "disables the name and type" do
          get base_url
          expect(response.status).to eq(200)
          expect(Capybara.string(response.body)).to have_css("input[name='organization[name]'][disabled]")
          expect(Capybara.string(response.body)).to have_css("select[name='organization[kind]'][disabled]")
          expect(response.body).to include "to change the name or organization type"
        end
      end

      context "paid" do
        before { FactoryBot.create(:invoice_with_payment, organization: current_organization) }

        it "disables the name" do
          get base_url
          expect(Capybara.string(response.body)).to have_css("input[name='organization[name]'][disabled]")
        end
      end

      context "with parking_notifications" do
        let(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: %w[parking_notifications]) }

        it "includes unregistered notifications" do
          get base_url
          expect(response.status).to eq(200)
          expect(response.body).to include "This includes unregistered notifications"
        end
      end
    end

    describe "landing" do
      it "renders" do
        get "/o/#{current_organization.to_param}/landing" # Stupid different URL
        expect(response.status).to eq(200)
        expect(assigns(:current_organization)).to eq current_organization
        expect(assigns(:passive_organization)).to eq current_organization
        expect(assigns(:page_id)).to eq "organized_manage_landing"
      end
    end

    describe "locations" do
      it "renders" do
        Country.united_states # Read replica
        get "#{base_url}/locations"
        expect(response.status).to eq(200)
        expect(response.media_type).to eq "text/html"
        expect(assigns(:current_organization)).to eq current_organization
        expect(assigns(:page_id)).to eq "organized_manage_locations"
        # Without a location, it renders a blank one
        body = Capybara.string(response.body)
        expect(body).to have_css("input[name='organization[locations_attributes][0][name]'][value='#{current_organization.name}']")
        expect(body).to have_css("input[name='organization[locations_attributes][0][address_record_attributes][city]'][required]")
      end
    end

    describe "update" do
      context "invalid" do
        it "shows the errors in one alert, not a flash besides" do
          put base_url, params: {organization_id: current_organization.to_param, id: current_organization.to_param, organization: {name: "Help"}}
          expect(response.body).to include "Invalid name"
          expect(flash[:error]).to be_blank
        end
      end

      context "dissallowed attributes" do
        let(:org_attributes) do
          {
            available_invitation_count: 10,
            embedable_user_email: current_user.email,
            auto_user_id: current_user.id,
            show_on_map: false,
            api_access_approved: false,
            approved: false,
            access_token: "stuff7",
            lock_show_on_map: true,
            is_invoiced: false
          }
        end
        let(:user2) { FactoryBot.create(:organization_user, organization: current_organization) }
        let(:update) do
          {
            direct_unclaimed_notifications: true,
            send_self_registration_email: true,
            # slug: 'short_name',
            slug: "cool name and stuffffff",
            available_invitation_count: "20",
            auto_user_id: current_user.id,
            embedable_user_email: user2.email,
            api_access_approved: true,
            approved: true,
            access_token: "things7",
            website: " www.drseuss.org",
            name: "some new name",
            kind: "bike_shop",
            is_invoiced: true,
            lock_show_on_map: false,
            show_on_map: true,
            locations_attributes: []
          }
        end
        # Website is also permitted, but we're manually setting it
        let(:permitted_update_keys) { [:kind, :auto_user_id, :embedable_user_email, :name, :website, :direct_unclaimed_notifications] }
        before do
          expect(user2).to be_present
          current_organization.update(org_attributes)
        end
        it "updates, sends message about maps" do
          put base_url, params: {organization_id: current_organization.to_param, id: current_organization.to_param, organization: update}
          expect(response).to redirect_to organization_manage_path(organization_id: current_organization.to_param)
          expect(flash[:success]).to be_present
          current_organization.reload
          # Ensure we can update what we think we can (not that much)
          expect(current_organization).to have_attributes update.slice(:name, :direct_unclaimed_notifications, :send_self_registration_email)
          # Test that the website and auto_user_id are set correctly
          expect(current_organization.auto_user_id).to eq user2.id
          expect(current_organization.website).to eq("http://www.drseuss.org")
          # Ensure we're protecting the correct attributes
          org_attributes.except(*permitted_update_keys).each do |key, value|
            expect(current_organization.send(key)).to eq value
          end
        end
      end
      context "with locations and normal show_on_map" do
        let(:state) { FactoryBot.create(:state) }
        let(:country) { state.country }
        let(:location1) { FactoryBot.create(:location, :with_address_record, organization: current_organization, name: "cool name") }
        let(:update) do
          {
            name: current_organization.name,
            show_on_map: true,
            short_name: "Something cool",
            kind: "ambassador",
            lightspeed_register_with_phone: true,
            locations_attributes: {
              "0" => {
                id: location1.id,
                name: "First shop",
                phone: "7272772727272",
                email: "stuff@goooo.com",
                publicly_visible: "1",
                impound_location: "false",
                default_impound_location: "0",
                _destroy: 0,
                address_record_attributes: {
                  postal_code: "2222222",
                  city: "First city",
                  region_record_id: state.id,
                  country_id: country.id,
                  street: "some street 2"
                }
              },
              Time.current.to_i.to_s => {
                name: "Second shop",
                phone: "7272772727272",
                email: "stuff@goooo.com",
                publicly_visible: "0",
                impound_location: "true",
                default_impound_location: "0",
                address_record_attributes: {
                  postal_code: "12243444",
                  city: "cool city",
                  region_record_id: state.id,
                  country_id: country.id,
                  street: "some street 2"
                }
              }
            }
          }
        end
        before do
          expect(update).to be_present
          expect(current_organization.show_on_map).to be_falsey
          expect(current_organization.lock_show_on_map).to be_falsey
        end
        context "update" do
          it "updates and adds the locations and shows on map" do
            expect(current_organization.kind).to_not eq "ambassador"
            expect {
              put base_url, params: {organization_id: current_organization.to_param, id: current_organization.to_param, organization: update}
            }.to change(Location, :count).by 1
            current_organization.reload
            expect(current_organization.show_on_map).to be_truthy
            expect(current_organization.kind).to_not eq "ambassador"
            expect(current_organization.lightspeed_register_with_phone).to be_truthy
            # Existing location is updated
            location1.reload
            expect(location1.organization).to eq current_organization
            expect(location1.name).to eq "First shop"
            expect(location1.phone).to eq "7272772727272"
            expect(location1.email).to eq "stuff@goooo.com"
            expect(location1.publicly_visible).to be_truthy
            expect(location1.impound_location).to be_falsey
            expect(location1.address_record).to have_attributes(street: "some street 2", city: "First City",
              postal_code: "2222222", region_record_id: state.id, country_id: country.id)

            # second location
            location2 = current_organization.locations.last
            expect(location2.name).to eq "Second shop"
            expect(location2.publicly_visible).to be_falsey
            expect(location2.impound_location).to be_truthy
            expect(location2.default_impound_location).to be_falsey
            expect(location2.address_record).to have_attributes(street: "some street 2", city: "Cool City",
              postal_code: "12243444", region_record_id: state.id, country_id: country.id)
          end
        end

        context "with address_record_attributes" do
          let(:address_record_attributes) do
            {street: "999 New St", city: "New City", postal_code: "99999"}
          end
          it "creates an address_record via nested attributes" do
            # IDK, dumb extra stuff
            current_organization.locations.each { it.really_destroy! }
            expect(current_organization.reload.locations.count).to eq 0
            AddressRecord.first&.destroy
            expect(AddressRecord.count).to eq 0

            put base_url, params: {
              organization_id: current_organization.to_param,
              organization: {
                locations_attributes: {
                  Time.current.to_i.to_s => {
                    name: "New Location",
                    address_record_attributes: address_record_attributes
                  }
                }
              }
            }
            expect(AddressRecord.count).to eq 1
            expect(current_organization.reload.locations.count).to eq 1

            location = current_organization.reload.locations.first
            expect(location.name).to eq "New Location"
            expect(location.address_record).to have_attributes(street: "999 New St", city: "New City", postal_code: "99999")
          end
          context "with existing address record" do
            it "updates address_record via nested attributes" do
              expect(location1.address_record).to be_present
              original_address_record_id = location1.address_record.id
              expect(AddressRecord.count).to eq 1
              put base_url, params: {
                organization_id: current_organization.to_param,
                organization: {
                  locations_attributes: {
                    "0" => {
                      id: location1.id,
                      name: "Other location",
                      address_record_attributes: address_record_attributes.merge(id: location1.address_record.id)
                    }
                  }
                }
              }
              expect(flash[:success]).to be_present
              expect(AddressRecord.count).to eq 1

              expect(location1.reload.address_record.id).to eq original_address_record_id
              expect(location1.name).to eq "Other location"
              expect(location1.address_record.reload).to have_attributes(street: "999 New St", city: "New City", postal_code: "99999")
            end

            context "with invalid address_record id" do
              it "updates address_record via nested attributes" do
                other_address_record = FactoryBot.create(:address_record)
                expect(location1.address_record).to be_present
                original_address_record_id = location1.address_record.id
                expect(AddressRecord.count).to eq 2
                put base_url, params: {
                  organization_id: current_organization.to_param,
                  organization: {
                    locations_attributes: {
                      "0" => {
                        id: location1.id,
                        name: "Other location",
                        address_record_attributes: address_record_attributes.merge(id: other_address_record.id)
                      }
                    }
                  }
                }
                expect(flash[:success]).to be_blank
                expect(AddressRecord.count).to eq 2

                # Location is not updated
                expect(location1.reload.address_record.id).to eq original_address_record_id
                expect(location1.name).to eq "cool name"
              end
            end
          end
        end

        context "matching short_name" do
          let!(:organization2) { FactoryBot.create(:organization, short_name: "cool short name") }
          it "doesn't update" do
            put base_url,
              params: {
                organization_id: current_organization.to_param,
                id: current_organization.to_param,
                organization: {kind: "property_management", short_name: "cool short name"}
              }

            expect(response.body).to include "1 error prevented this Organization from being saved"
            current_organization.reload
            expect(current_organization.short_name).to_not eq "cool short name"
            expect(current_organization.kind).to_not eq "property_management"
          end
        end

        context "removing a location" do
          before { update[:locations_attributes]["0"][:_destroy] = 1 }
          it "removes the location" do
            expect(location1).to be_present
            expect(current_organization.locations.count).to eq 1

            expect {
              put base_url,
                params: {
                  organization_id: current_organization.to_param,
                  id: current_organization.to_param,
                  organization: update.merge(kind: "bike_shop", short_name: "cool other name")
                }
              # Because we added 1 location and deleted 1 location
            }.to change(Location, :count).by 0

            current_organization.reload
            expect(Location.where(id: location1.id).count).to eq 0
            expect(current_organization.short_name).to eq "cool other name"

            expect(current_organization.locations.count).to eq 1
            location = current_organization.locations.first
            expect(location.name).to eq "Second shop"
            expect(location.address_record).to have_attributes(street: "some street 2", city: "Cool City")
          end
          context "location is default impound location" do
            let!(:current_organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: "impound_bikes") }
            let(:location1) { FactoryBot.create(:location, :with_address_record, organization: current_organization, name: "cool name", impound_location: true) }
            let(:blocked_destroy_params) do
              # Only pass one location, and keep it default impound location
              update.merge(kind: "bike_shop",
                short_name: "cool other name",
                locations_attributes: {
                  "0" => update[:locations_attributes]["0"].merge(default_impound_location: "1")
                })
            end
            it "does not remove" do
              UpdateOrganizationAssociationsJob.new.perform(location1.organization_id)
              location1.reload
              expect(location1.default_impound_location?).to be_truthy
              expect(location1.destroy_forbidden?).to be_truthy
              expect(current_organization.reload.locations.count).to eq 1
              expect(current_organization.default_impound_location&.id).to eq location1.id

              expect {
                put base_url,
                  params: {
                    organization_id: current_organization.to_param,
                    id: current_organization.to_param,
                    organization: blocked_destroy_params
                  }
                current_organization.reload
              }.to raise_error(/impound/i)

              current_organization.reload
              expect(current_organization.default_impound_location&.id).to eq location1.id
              expect(Location.where(id: location1.id).count).to eq 1
            end
          end
        end

        context "only updating location" do
          let(:update) do
            {
              name: "new shop",
              phone: "7272772727272",
              email: "stuff@goooo.com",
              publicly_visible: false,
              address_record_attributes: {
                postal_code: "60608",
                city: "Chicago",
                region_record_id: state.id,
                country_id: state.country_id,
                street: "1300 W 14th Pl"
              }
            }
          end
          let(:state) { State.find_or_create_by(name: "Illinois", abbreviation: "IL", country: Country.united_states) }
          include_context :geocoder_real
          it "still updates the organization" do
            expect(current_organization.locations.count).to eq 0
            expect(current_organization.search_coordinates_set?).to be_falsey
            initial_cache_key = current_organization.cache_key_with_version

            VCR.use_cassette("organized_manages-create-location", match_requests_on: [:path]) do
              Sidekiq::Job.clear_all
              # Need to inline to process UpdateOrganizationAssociationsJob
              Sidekiq::Testing.inline! do
                expect {
                  patch base_url,
                    params: {
                      organization_id: current_organization.to_param,
                      id: current_organization.to_param,
                      organization: {locations_attributes: {Time.current.to_i.to_s => update}}
                    }
                }.to change(Location, :count).by 1
              end
            end

            current_organization.reload
            expect(current_organization.locations.count).to eq 1
            location = current_organization.locations.first

            expect(location.name).to eq "new shop"
            expect(location.phone).to eq "7272772727272"
            expect(location.email).to eq "stuff@goooo.com"
            expect(location.publicly_visible).to be_falsey
            expect(location.address_record).to have_attributes(street: "1300 W 14th Pl", city: "Chicago", postal_code: "60608")
            expect(location.latitude).to be_within(0.1).of(41.8)
            expect(location.longitude).to be_within(0.1).of(-87.6)

            expect(current_organization.to_coordinates).to eq [location.latitude, location.longitude]
            expect(current_organization.search_coordinates_set?).to be_truthy
            expect(current_organization.cache_key_with_version).to_not eq initial_cache_key
          end
        end
      end
    end

    describe "destroy" do
      context "standard organization" do
        it "destroys" do
          expect_any_instance_of(AdminNotifier).to receive(:for_organization).with(organization: current_organization, user: current_user, type: "organization_destroyed")
          expect {
            delete base_url
          }.to change(Organization, :count).by(-1)
          expect(response).to redirect_to user_root_url
          expect(flash[:notice]).to be_present
        end
      end
      context "organization with an invoice" do
        it "does not destroy" do
          current_organization.update_attribute :is_invoiced, true
          expect {
            delete base_url
          }.to change(Organization, :count).by(0)
          expect(response).to redirect_to organization_manage_path(organization_id: current_organization.to_param)
          expect(flash[:notice]).to be_present
        end
      end
    end
  end
end
