require "rails_helper"

RSpec.describe BikeJobs::UnmergePosRegistrationJob, type: :job do
  let(:match) { FactoryBot.create(:pos_registration_match, :different_email, status: :confirmed) }
  let(:bike) { match.bike }
  let(:pos_bike) { match.pos_bike }
  let(:user) { bike.user }

  context "with what the owner added" do
    let!(:public_image) { FactoryBot.create(:public_image, imageable: bike) }
    let!(:component) { FactoryBot.create(:component, bike:) }
    let!(:bike_sticker) { FactoryBot.create(:bike_sticker_claimed, bike:, user:) }
    let!(:bike_organization) { FactoryBot.create(:bike_organization, bike:) }
    let!(:notification) { FactoryBot.create(:notification, user:, bike:, kind: :finished_registration) }
    let!(:vehicle_specification) { VehicleSpecification.create!(bike_obj: bike, bikebook_market: "CA") }
    let!(:pos_vehicle_specification) { VehicleSpecification.create!(bike_obj: pos_bike, bikebook_model_id: 12, bikebook_market: "US") }
    before do
      bike.update!(frame_model: "Roadster", year: 2024)
      pos_bike.update!(year: 2023, marked_user_hidden: true)
      BikeJobs::MergePosRegistrationJob.new.perform(match.id)
    end

    it "puts both registrations back as they were" do
      pos_ownership = pos_bike.current_ownership
      expect(match.reload.status).to eq "merged"
      expect(pos_ownership.reload).to have_attributes(user_id: user.id, claimed: true)
      expect(Bike.unscoped.find(bike.id).deleted_at).to be_present

      expect(match.unmerge!).to eq match
      expect(match.reload.status).to eq "declined"
      expect(match.merge_record["unmerged_at"]).to be_within(5).of(Time.current.to_i)
      expect(bike.reload).to have_attributes(deleted_at: nil, frame_model: "Roadster", year: 2024)
      expect(pos_bike.reload).to have_attributes(frame_model: nil, year: 2023, user_hidden: true)
      expect(pos_ownership.reload).to have_attributes(user_id: nil, claimed: false, owner_email: "shop-customer@example.com")
      expect(PublicImage.unscoped.find(public_image.id).imageable_id).to eq bike.id
      expect([component, bike_organization, notification].map { it.reload.bike_id }).to eq([bike.id] * 3)
      expect(bike_sticker.reload).to have_attributes(bike_id: bike.id, previous_bike_id: nil)
      expect(BikeStickerUpdate.where(bike_id: pos_bike.id)).to be_empty
      expect(VehicleSpecification.find(vehicle_specification.id)).to have_attributes(bike_obj_id: bike.id, bikebook_market: "CA")
      expect(pos_vehicle_specification.reload).to have_attributes(bikebook_model_id: 12, bikebook_market: "US")
      expect(bike.normalized_serial_segments.pluck(:segment)).to include(bike.serial_normalized_no_space)
      expect(CallbackJobs::AfterBikeSaveJob.jobs.map { it["args"] }).to include([bike.id, false, true], [pos_bike.id, false, true])
      # Kept separate, so the finder doesn't merge it again
      BikeJobs::PosRegistrationMatchFinderJob.new.perform(bike.id)
      expect(match.reload.status).to eq "declined"
      expect(BikeJobs::MergePosRegistrationJob.jobs).to be_empty
    end

    it "won't undo it twice" do
      match.unmerge!
      expect { match.unmerge! }.to raise_error(described_class::Error, /isn't merged/)
    end

    context "when a moved sticker was claimed onto another bike since" do
      before { bike_sticker.reload.update_columns(bike_id: FactoryBot.create(:bike).id) }

      it "doesn't undo it" do
        expect { match.unmerge! }.to raise_error(described_class::Error, /bike_stickers #{bike_sticker.id}/)
        expect(match.reload.status).to eq "merged"
      end
    end

    context "when the shop's registration was marked stolen and recovered since" do
      before do
        stolen_record = FactoryBot.create(:stolen_record, bike: pos_bike.reload)
        stolen_record.add_recovery_information
      end

      it "doesn't undo it" do
        expect(StolenRecord.current.where(bike_id: pos_bike.id)).to be_empty
        expect { match.unmerge! }.to raise_error(described_class::Error, /marked stolen/)
        expect(Bike.unscoped.find(bike.id).deleted_at).to be_present
      end
    end

    context "when the shop's registration was impounded since" do
      before { FactoryBot.create(:impound_record, bike: pos_bike.reload) }

      it "undoes it" do
        match.unmerge!
        expect(bike.reload.deleted_at).to be_nil
      end
    end

    context "when the merge gave the owner's account the shop's organization access" do
      let(:pos_organization_id) { pos_bike.bike_organizations.first.organization_id }
      let!(:shop_access) { UserRegistrationOrganization.create!(user:, organization_id: pos_organization_id, all_bikes: true) }
      let!(:own_access) { UserRegistrationOrganization.create!(user:, organization: bike_organization.organization) }
      let(:other_bike) { FactoryBot.create(:bike, :with_ownership_claimed, user:) }
      let!(:shop_membership) { BikeOrganization.create!(bike: other_bike, organization_id: pos_organization_id) }

      it "removes it" do
        match.unmerge!
        expect(UserRegistrationOrganization.where(id: shop_access.id)).to be_empty
        expect(BikeOrganization.where(id: shop_membership.id)).to be_empty
        expect(own_access.reload.deleted_at).to be_nil
        expect(pos_bike.reload.bike_organizations.pluck(:organization_id)).to include(pos_organization_id)
      end

      context "when the shop registered another of the owner's bikes after the merge" do
        let!(:shop_bike) do
          FactoryBot.create(:bike_organized, :with_ownership_claimed, user:,
            creation_organization: Organization.find(pos_organization_id), created_at: Time.current)
        end

        it "keeps the shop's access" do
          match.unmerge!
          expect(shop_access.reload.deleted_at).to be_nil
          expect(shop_membership.reload.deleted_at).to be_nil
          expect(shop_bike.reload.bike_organizations.pluck(:organization_id)).to eq([pos_organization_id])
        end
      end

      context "when the access wasn't to all the account's bikes" do
        before { shop_access.update_columns(all_bikes: false) }

        it "keeps the account's bikes' memberships" do
          match.unmerge!
          expect(UserRegistrationOrganization.where(id: shop_access.id)).to be_empty
          expect(shop_membership.reload.deleted_at).to be_nil
        end
      end
    end

    context "when the shop's registration was transferred after the merge" do
      before do
        BikeServices::OwnershipTransferer.find_or_create(pos_bike.reload, updator: user, new_owner_email: "next-owner@example.com")
      end

      it "doesn't undo it" do
        expect { match.unmerge! }.to raise_error(described_class::Error, /transferred/)
        expect(match.reload.status).to eq "merged"
        expect(Bike.unscoped.find(bike.id).deleted_at).to be_present
      end
    end
  end

  context "when the shop's registration had no location" do
    before do
      address_record = FactoryBot.create(:address_record, kind: :bike, bike_id: bike.id)
      bike.update_columns(address_record_id: address_record.id, address_set_manually: true)
      pos_bike.update_columns(latitude: nil, longitude: nil)
      BikeJobs::MergePosRegistrationJob.new.perform(match.id)
    end

    it "doesn't keep the owner's" do
      expect(pos_bike.reload.latitude).to be_present
      match.unmerge!
      expect(pos_bike.reload).to have_attributes(latitude: nil, longitude: nil)
    end
  end

  context "when the owner's registration appeared abandoned" do
    before do
      FactoryBot.create(:parking_notification, bike:, kind: "appears_abandoned_notification")
      BikeJobs::MergePosRegistrationJob.new.perform(match.id)
    end

    it "doesn't leave the shop's abandoned" do
      expect(pos_bike.reload.status).to eq "status_abandoned"
      match.unmerge!
      CallbackJobs::AfterBikeSaveJob.drain
      expect(pos_bike.reload.status).to eq "status_with_owner"
      expect(bike.reload.status).to eq "status_abandoned"
    end
  end

  context "when the registrations had different paints" do
    let(:paint) { FactoryBot.create(:paint) }
    let(:pos_paint) { FactoryBot.create(:paint) }
    before do
      bike.update!(paint:)
      pos_bike.update!(paint: pos_paint, marked_user_hidden: true)
      BikeJobs::MergePosRegistrationJob.new.perform(match.id)
    end

    it "counts each paint's bikes, hidden too" do
      match.unmerge!
      expect(pos_bike.reload.user_hidden).to be_truthy
      expect([paint.reload.bikes_count, pos_paint.reload.bikes_count]).to eq([1, 1])
    end
  end

  context "when the owner's registration had an alert" do
    let!(:user_alert) { FactoryBot.create(:user_alert, user:, bike:, kind: :unfinished_registration) }
    before do
      UserAlert.refresh_alert_slugs(user)
      BikeJobs::MergePosRegistrationJob.new.perform(match.id)
      UserAlert.refresh_alert_slugs(user.reload)
    end

    it "shows it on the account again" do
      expect(user.reload.alert_slugs).to eq([])
      match.unmerge!
      expect(user_alert.reload.resolved_at).to be_nil
      expect(user.reload.alert_slugs).to eq(["unfinished_registration"])
    end
  end

  context "when the owner's registration had no vehicle specification and the shop's had none" do
    before { BikeJobs::MergePosRegistrationJob.new.perform(match.id) }

    it "leaves none" do
      match.unmerge!
      expect(VehicleSpecification.where(bike_obj_id: [bike.id, pos_bike.id])).to be_empty
    end
  end

  context "when its record has no after for each row, from before undo existed" do
    before do
      FactoryBot.create(:component, bike:)
      BikeJobs::MergePosRegistrationJob.new.perform(match.id)
      match.reload.update!(merge_record: match.merge_record.merge("changes" => match.merge_record["changes"].map { it.except("after") }))
    end

    it "doesn't undo it" do
      expect { match.unmerge! }.to raise_error(described_class::Error, /too old/)
    end
  end

  context "when it was merged before merges were recorded" do
    before { match.update!(status: :merged, merged_at: Time.current) }

    it "doesn't undo it" do
      expect { match.unmerge! }.to raise_error(described_class::Error, /before merges were recorded/)
    end
  end
end
