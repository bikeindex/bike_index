require "rails_helper"

RSpec.describe PublicImagesController, type: :request do
  include_context :request_spec_logged_in_as_user_if_present
  let(:base_url) { "/public_images" }

  describe "create" do
    let(:current_user) { FactoryBot.create(:superuser) }
    context "image larger than MAX_FILE_SIZE" do
      let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed) }
      let!(:current_user) { bike.current_ownership.creator }
      it "responds payload_too_large and does not create" do
        stub_const("PublicImageUploader::MAX_FILE_SIZE", 1)
        expect {
          post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
        }.to_not change(PublicImage, :count)
        expect(response).to have_http_status(413)
        expect(response.parsed_body["error"]).to match(/too large/i)
      end
    end
    context "bike" do
      let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed) }
      let!(:current_user) { bike.current_ownership.creator }
      context "valid owner" do
        it "creates an image" do
          bike.update_column :updated_at, Time.current - 1.hour
          Sidekiq::Job.clear_all
          post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
          expect(CallbackJobs::AfterBikeSaveJob.jobs.count).to eq 1
          CallbackJobs::AfterBikeSaveJob.drain
          expect(bike.reload.updated_at).to be_within(1).of Time.current
          expect(bike.public_images.first.name).to eq "cool name"
        end
        context "with an image file" do
          let(:file) { Rack::Test::UploadedFile.new(File.open(File.join(Rails.root, "/spec/fixtures/bike.jpg"))) }
          # Versions only defer to the job with remote (fog) storage; simulate production
          # since test uses local file storage, which processes inline
          before { allow_any_instance_of(PublicImage).to receive(:remote_storage?).and_return(true) }
          it "renders the original and wires the image-fallback for the backgrounded versions" do
            Sidekiq::Job.clear_all
            post base_url, params: {bike_id: bike.id, public_image: {image: file}, format: :js}
            expect(response).to have_http_status(:ok)
            public_image = bike.reload.public_images.first
            expect(public_image.image).to be_present
            expect(CarrierWaveProcessJob.jobs.count).to eq 1 # version generation deferred
            # freshly stored original is shown immediately; if a version url 404s before the
            # worker finishes, image_fallback_controller swaps back to this original
            expect(response.body).to include("/uploads/Pu/#{public_image.id}/bike.jpg")
            expect(response.body).to_not include("small_bike.jpg")
            expect(response.body).to include("image-fallback")
            expect(response.body).to include("image-fallback#fallBack")
            public_image.image.remove!
          end
        end
        context "merged into its shop's POS registration" do
          let(:pos_registration_match) { FactoryBot.create(:pos_registration_match, status: :merged, user: current_user) }
          let(:bike) { pos_registration_match.bike }
          let!(:current_user) { FactoryBot.create(:user_confirmed) }
          before { bike.destroy! }

          it "adds it to the POS registration, from a page opened before the merge" do
            post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
            expect(pos_registration_match.pos_bike.public_images.pluck(:name)).to eq(["cool name"])
            expect(PublicImage.unscoped.where(imageable: bike).count).to eq 0
          end

          it "doesn't add it once the POS registration is deleted too" do
            pos_registration_match.pos_bike.destroy!
            post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
            expect(response.status).to eq 404
            pos_registration_match.pos_bike.really_destroy!
            post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
            expect(response.status).to eq 404
            expect(PublicImage.unscoped.where(imageable: bike).count).to eq 0
          end
        end
        context "user hidden" do
          it "creates an image" do
            bike.update(marked_user_hidden: true)
            bike.update_column :updated_at, Time.current - 1.hour
            expect(bike.reload.user_hidden).to be_truthy
            expect(bike.thumb_path).to be_blank
            Sidekiq::Job.clear_all
            post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
            expect(CallbackJobs::AfterBikeSaveJob.jobs.count).to eq 1
            CallbackJobs::AfterBikeSaveJob.drain
            expect(bike.reload.updated_at).to be_within(1).of Time.current
            expect(bike.public_images.first.name).to eq "cool name"
          end
        end
        context "stolen bike" do
          let(:bike) { FactoryBot.create(:bike, :with_stolen_record, :with_ownership_claimed) }
          it "creates an image, runs StolenProcessor" do
            expect(bike.reload.current_stolen_record_id).to be_present
            expect(ImageServices::StolenProcessor).to receive(:update_alert_images)
            bike.update_column :updated_at, Time.current - 1.hour
            Sidekiq::Testing.inline! do
              post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
            end
            expect(bike.reload.updated_at).to be_within(1).of Time.current
            expect(bike.public_images.first.name).to eq "cool name"
          end
        end
      end
      context "org authorized" do
        let(:current_organization) { FactoryBot.create(:organization) }
        let!(:current_user) { FactoryBot.create(:organization_user, organization: current_organization) }
        let(:bike) { FactoryBot.create(:bike_organized, :with_ownership_claimed, creation_organization: current_organization) }
        it "creates an image" do
          bike.reload
          expect(bike.can_edit_claimed_organizations.pluck(:id)).to eq([current_organization.id])
          expect(bike.authorized?(current_user)).to be_truthy
          Sidekiq::Job.clear_all
          expect {
            post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
          }.to change(PublicImage, :count).by 1
          bike.reload
          expect(bike.public_images.first.name).to eq "cool name"
          expect(CallbackJobs::AfterBikeSaveJob).to have_enqueued_sidekiq_job(bike.id, false, true)
        end
      end
      context "no user" do
        let(:current_user) { nil }
        it "does not create an image" do
          expect {
            post base_url, params: {bike_id: bike.id, public_image: {name: "cool name"}, format: :js}
            expect(response.code).to eq("401")
          }.to change(PublicImage, :count).by 0
        end
      end
    end
    context "bike_version" do
      let(:bike_version) { FactoryBot.create(:bike_version, owner: current_user) }
      context "valid owner" do
        it "creates an image" do
          bike_version.update_column :updated_at, Time.current - 1.hour
          Sidekiq::Job.clear_all
          post base_url, params: {bike_id: bike_version.id, imageable_type: "BikeVersion",
                                  public_image: {name: "cool name"}, format: :js}
          expect(CallbackJobs::AfterBikeSaveJob.jobs.count).to eq 0
          expect(bike_version.reload.updated_at).to be_within(1).of Time.current
          expect(bike_version.public_images.first.name).to eq "cool name"
        end
        context "user hidden" do
          it "creates an image" do
            bike_version.update(visibility: "user_hidden")
            expect(bike_version.thumb_path).to be_blank
            Sidekiq::Job.clear_all
            post base_url, params: {bike_id: bike_version.id, imageable_type: "BikeVersion",
                                    public_image: {name: "cool name"}, format: :js}
            expect(CallbackJobs::AfterBikeSaveJob.jobs.count).to eq 0
            expect(bike_version.reload.updated_at).to be_within(1).of Time.current
            expect(bike_version.public_images.first.name).to eq "cool name"
            expect(bike_version.public_images.first.is_private).to be_falsey
          end
        end
      end
    end
    context "blog" do
      let(:blog) { FactoryBot.create(:blog) }
      let(:file) { Rack::Test::UploadedFile.new(File.open(File.join(Rails.root, "/spec/fixtures/bike.jpg"))) }
      context "admin authorized" do
        # The html is what UI::Forms::Files::UploadMultiple appends to the list it's already showing
        it "creates an image, answering with the item's markup" do
          post base_url, params: {blog_id: blog.id, public_image: {name: "cool name", image: file}, format: :js}
          blog.reload
          public_image = blog.public_images.first
          expect(public_image.name).to eq "cool name"
          expect(json_result[:html]).to include("id=\"image-#{public_image.id}\"")
          expect(json_result[:html]).to include("admin--public-image#destroy")
          expect(json_result[:html]).to include("name=\"blog[index_image_id]\"")
        end

        context "with an unstorable file" do
          let(:file) { Rack::Test::UploadedFile.new(File.open(File.join(Rails.root, "/spec/fixtures/manufacturer-test-import.csv"))) }

          it "answers with the reason rather than markup" do
            expect {
              post base_url, params: {blog_id: blog.id, public_image: {name: "cool name", image: file}, format: :js}
            }.to_not change(PublicImage, :count)
            expect(response.code).to eq("422")
            expect(json_result[:error]).to be_present
          end
        end
        context "blog_id not given" do
          it "creates an image" do
            expect {
              post base_url, params: {blog_id: "", public_image: {name: "cool name", image: file}, format: :js}
            }.to change(PublicImage, :count).by 1
            expect(json_result).to be_present
          end
        end
      end
      context "not admin" do
        let(:current_user) { FactoryBot.create(:user_confirmed) }
        it "does not create an image" do
          expect {
            post base_url, params: {blog_id: blog.id, public_image: {name: "cool name", image: file}, format: :js}
            expect(response.code).to eq("401")
          }.to change(PublicImage, :count).by 0
        end
      end
    end
    context "organization" do
      let(:current_organization) { FactoryBot.create(:organization) }
      context "admin authorized" do
        it "creates an image" do
          post base_url, params: {organization_id: current_organization.to_param, public_image: {name: "cool name"}, format: :js}
          current_organization.reload
          expect(current_organization.public_images.first.name).to eq "cool name"
        end
      end
      context "not admin" do
        let(:current_user) { FactoryBot.create(:organization_admin, organization: current_organization) }
        it "does not create an image" do
          expect {
            post base_url, params: {organization_id: current_organization.to_param, public_image: {name: "cool name"}, format: :js}
            expect(response.code).to eq("401")
          }.to change(PublicImage, :count).by 0
        end
      end
    end
    context "mail_snippet" do
      let(:mail_snippet) { FactoryBot.create(:mail_snippet) }
      let(:file) { Rack::Test::UploadedFile.new(File.open(File.join(Rails.root, "/spec/fixtures/bike.jpg"))) }
      context "admin authorized" do
        it "creates an image, answering with markup that can't be deleted or made primary" do
          post base_url, params: {mail_snippet_id: mail_snippet.to_param, public_image: {name: "cool name", image: file}, format: :js}
          mail_snippet.reload
          expect(mail_snippet.public_images.first.name).to eq "cool name"
          expect(json_result[:html]).to_not include("admin--public-image#destroy")
          expect(json_result[:html]).to_not include("index_image_id")
        end
      end
      context "not admin" do
        let(:current_user) { FactoryBot.create(:user_confirmed) }
        it "does not create an image" do
          expect {
            post base_url, params: {organization_id: mail_snippet.to_param, public_image: {name: "cool name"}, format: :js}
            expect(response.code).to eq("401")
          }.to change(PublicImage, :count).by 0
        end
      end
    end
  end

  describe "destroy" do
    let(:mail_snippet) { FactoryBot.create(:mail_snippet) }
    context "blog, from the admin image list" do
      let(:current_user) { FactoryBot.create(:superuser) }
      let!(:public_image) { FactoryBot.create(:public_image, imageable: FactoryBot.create(:blog)) }

      # A redirect would have the fetch render the whole edit page, only to discard it
      it "answers no content" do
        expect {
          delete "#{base_url}/#{public_image.id}", headers: {"Accept" => "application/json"}
        }.to change(PublicImage, :count).by(-1)
        expect(response.status).to eq 204
      end

      context "not admin" do
        let(:current_user) { FactoryBot.create(:user_confirmed) }

        it "answers unauthorized rather than redirecting" do
          expect {
            delete "#{base_url}/#{public_image.id}", headers: {"Accept" => "application/json"}
          }.to_not change(PublicImage, :count)
          expect(response.status).to eq 401
        end
      end
    end
    context "mail_snippet" do
      it "rejects the destroy" do
        public_image = FactoryBot.create(:public_image,
          imageable_type: "MailSnippet",
          imageable: mail_snippet)
        public_image.reload
        expect {
          delete "#{base_url}/#{public_image.id}"
        }.not_to change(PublicImage, :count)
        expect(flash).to be_present
      end
    end
    describe "bike" do
      let(:current_user) { FactoryBot.create(:user_confirmed) }
      let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, user: current_user) }
      let!(:public_image) { FactoryBot.create(:public_image, imageable: bike) }
      it "allows the destroy of public_image" do
        bike = FactoryBot.create(:bike, :with_ownership_claimed, user: current_user)
        public_image = FactoryBot.create(:public_image, imageable: bike)
        bike.reload
        expect(bike.authorized?(current_user)).to be_truthy
        expect {
          delete "#{base_url}/#{public_image.id}"
        }.to change(PublicImage, :count).by(-1)
      end
      it "redirects to the bike when the image's own page is the referer" do
        expect {
          delete "#{base_url}/#{public_image.id}",
            headers: {"HTTP_REFERER" => "http://www.example.com#{base_url}/#{public_image.id}"}
        }.to change(PublicImage, :count).by(-1)
        expect(response).to redirect_to(edit_bike_path(bike))
      end

      context "owner and hidden bike" do
        it "allows the destroy" do
          bike.update(marked_user_hidden: true)
          expect(bike.reload.user_hidden?).to be_truthy
          expect(bike.authorized?(current_user)).to be_truthy
          expect {
            delete "#{base_url}/#{public_image.id}?edit_template=redirect_page"
          }.to change(PublicImage, :count).by(-1)
          expect(response).to redirect_to(edit_bike_path(bike, edit_template: "redirect_page"))
        end
      end
      context "non owner" do
        let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed) }
        it "rejects the destroy" do
          expect(bike.authorized?(current_user)).to be_falsey
          expect {
            delete "#{base_url}/#{public_image.id}"
          }.not_to change(PublicImage, :count)
        end
      end
    end
    describe "bike_version" do
      let(:current_user) { FactoryBot.create(:user_confirmed) }
      let(:bike_version) { FactoryBot.create(:bike_version, owner: current_user) }
      let!(:public_image) { FactoryBot.create(:public_image, imageable: bike_version) }
      context "with owner" do
        it "allows the destroy of public_image" do
          expect(bike_version.reload.authorized?(current_user)).to be_truthy
          expect {
            delete "#{base_url}/#{public_image.id}"
          }.to change(PublicImage, :count).by(-1)
          expect(response).to redirect_to(edit_bike_version_path(bike_version))
        end
        context "owner and hidden bike" do
          it "allows the destroy" do
            bike_version.update(visibility: "user_hidden")
            expect(bike_version.reload.authorized?(current_user)).to be_truthy
            expect {
              delete "#{base_url}/#{public_image.id}?edit_template=redirect_page&imageable_type=BikeVersion"
            }.to change(PublicImage, :count).by(-1)
            expect(response).to redirect_to(edit_bike_version_path(bike_version, edit_template: "redirect_page"))
          end
        end
      end
      context "non owner" do
        let(:bike_version) { FactoryBot.create(:bike_version) }
        it "rejects the destroy" do
          expect(bike_version.reload.authorized?(current_user)).to be_falsey
          expect {
            delete "#{base_url}/#{public_image.id}"
          }.not_to change(PublicImage, :count)
        end
      end
    end
  end

  describe "show" do
    let(:user) { nil }
    it "renders" do
      public_image = FactoryBot.create(:public_image)
      get "#{base_url}/#{public_image.id}"
      expect(response.code).to eq("200")
      expect(response).to render_template("show")
      expect(flash).to_not be_present
    end
    context "private" do
      let(:public_image) { FactoryBot.create(:public_image, is_private: true) }
      it "redirects" do
        get "#{base_url}/#{public_image.id}"
        expect(response.status).to eq 404
      end
    end
  end

  context "with bike" do
    let(:current_user) { FactoryBot.create(:user_confirmed) }
    let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, user: current_user) }
    let!(:public_image) { FactoryBot.create(:public_image, imageable: bike) }

    describe "show" do
      it "renders the owner's view" do
        get "#{base_url}/#{public_image.id}"
        expect(response.code).to eq("200")
        expect(response.body).to match(t("public_images.show.looks_like_this_is_your_image"))
      end
    end

    describe "edit" do
      it "renders" do
        expect(bike.authorized?(current_user)).to be_truthy
        get "#{base_url}/#{public_image.id}/edit"
        expect(response.code).to eq("200")
        expect(response).to render_template("edit")
        expect(flash).to_not be_present
      end
      context "not owner" do
        let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed) }
        it "redirects" do
          expect(bike.authorized?(current_user)).to be_falsey
          get "#{base_url}/#{public_image.id}/edit"
          expect(response).to redirect_to registration_path(bike)
        end
      end
    end

    describe "update" do
      it "updates things and go back to editing the bike" do
        expect(bike.reload.owner).to eq(current_user)
        expect {
          put "#{base_url}/#{public_image.id}", params: {public_image: {name: "Food"}}
        }.to change(CallbackJobs::AfterBikeSaveJob.jobs, :count).by(1)
        expect(response).to redirect_to(edit_bike_url(bike))
        expect(public_image.reload.name).to eq("Food")
      end
      context "not owner" do
        let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed) }
        it "does not update" do
          og_name = public_image.name
          expect(bike.authorized?(current_user)).to be_falsey
          expect {
            put "#{base_url}/#{public_image.id}", params: {public_image: {name: "Food"}}
          }.to change(CallbackJobs::AfterBikeSaveJob.jobs, :count).by(0)
          expect(public_image.reload.name).to eq(og_name)
        end
      end
      context "kind" do
        it "updates" do
          expect(public_image.kind).to eq "photo_uncategorized"
          expect {
            patch "#{base_url}/#{public_image.id}", params: {kind: "photo_of_user_with_bike"}
          }.to change(CallbackJobs::AfterBikeSaveJob.jobs, :count).by(1)
          expect(public_image.reload.kind).to eq("photo_of_user_with_bike")
          # And changing from a non-default kind
          put "#{base_url}/#{public_image.id}", params: {kind: "photo_of_serial"}
          expect(public_image.reload.kind).to eq("photo_of_serial")
        end
      end
    end

    describe "is_private" do
      # This is a legacy endpoint. Should be moved into update, but I'm not sure if there are other places where it's used
      # ... and it's currently working, so leaving it 2020-12
      context "is_private true" do
        it "marks image private" do
          expect(bike.reload.owner).to eq(current_user)
          Sidekiq::Job.clear_all
          post "#{base_url}/#{public_image.id}/is_private", params: {is_private: "true"}
          public_image.reload
          expect(public_image.is_private).to be_truthy
          expect(CallbackJobs::AfterBikeSaveJob).to have_enqueued_sidekiq_job(bike.id, false, true)
        end
      end
      context "is_private false" do
        let(:public_image) { FactoryBot.create(:public_image, imageable: bike, is_private: true) }
        it "marks bike not private" do
          expect(bike.reload.owner).to eq(current_user)
          Sidekiq::Job.clear_all
          post "#{base_url}/#{public_image.id}/is_private", params: {is_private: false}
          public_image.reload
          expect(public_image.is_private).to be_falsey
          expect(CallbackJobs::AfterBikeSaveJob).to have_enqueued_sidekiq_job(bike.id, false, true)
        end
      end
      context "non owner" do
        let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed) }
        it "does not update" do
          post "#{base_url}/#{public_image.id}/is_private", params: {is_private: "true"}
          expect(public_image.is_private).to be_falsey
        end
      end
    end

    describe "order" do
      let(:other_ownership) { FactoryBot.create(:ownership) }
      let(:public_image_1) { FactoryBot.create(:public_image, imageable: bike) }
      let(:public_image_2) { FactoryBot.create(:public_image, imageable: bike, listing_order: 2) }
      let(:public_image_3) { FactoryBot.create(:public_image, imageable: bike, listing_order: 3) }
      let(:public_image_other) { FactoryBot.create(:public_image, imageable: other_ownership.bike, listing_order: 0) }

      it "updates the listing order" do
        expect([public_image_1, public_image_2, public_image_3, public_image_other]).to be_present
        expect(public_image_other.listing_order).to eq 0
        expect(public_image_3.listing_order).to eq 3
        expect(public_image_2.listing_order).to eq 2
        expect(public_image_1.listing_order).to be < 2
        list_order = [public_image_3.id, public_image_1.id, public_image_other.id, public_image_2.id]
        Sidekiq::Job.clear_all
        post "#{base_url}/order", params: {list_of_photos: list_order.map(&:to_s)}

        expect(public_image_3.reload.listing_order).to eq 1
        expect(public_image_2.reload.listing_order).to eq 4
        expect(public_image_1.reload.listing_order).to eq 2
        expect(public_image_other.reload.listing_order).to eq 0
        expect(CallbackJobs::AfterBikeSaveJob).to have_enqueued_sidekiq_job(bike.id, false, true)
      end
    end
  end
end
