require "rails_helper"

RSpec.describe BikeJobs::PosRegistrationMatchFinderJob, type: :job do
  let(:instance) { described_class.new }
  let(:user) { FactoryBot.create(:user_confirmed) }
  let(:manufacturer) { FactoryBot.create(:manufacturer) }
  let(:serial_number) { "WTU123C4567" }
  let(:creation_state_origin) { "web" }
  let(:creation_pos_kind) { "" }
  let(:creation_organization) { nil }
  let(:bike) do
    FactoryBot.create(:bike, :with_ownership_claimed, user:, manufacturer:, serial_number:, creation_state_origin:,
      creation_pos_kind:, creation_organization:, claimed_at: Time.current)
  end
  let(:pos_bike_factory) { :bike_lightspeed_pos }
  let(:pos_owner_email) { user.email }
  let(:pos_created_at) { Time.current - 30.days }
  let!(:pos_bike) do
    FactoryBot.create(pos_bike_factory, owner_email: pos_owner_email, manufacturer:, serial_number:, created_at: pos_created_at)
  end

  # Registration saves serial segments, and the new bike's DuplicateBikeFinderJob groups them before it enqueues this job
  def perform_for(new_bike)
    Bike.unscoped.where(serial_normalized_no_space: new_bike.serial_normalized_no_space).find_each do
      it.create_normalized_serial_segments if it.normalized_serial_segments.none?
    end
    BikeJobs::DuplicateBikeFinderJob.new.perform(new_bike.id)
    instance.perform(new_bike.id)
  end

  shared_examples "records a match" do
    it "records a match" do
      perform_for(bike)
      expect(PosRegistrationMatch.pluck(:bike_id, :pos_bike_id)).to eq([[bike.id, pos_bike.id]])
    end
  end

  it "records a pending merge candidate once" do
    expect(pos_bike.current_ownership.user_id).to eq user.id
    expect {
      perform_for(bike)
      perform_for(bike)
    }.to change(PosRegistrationMatch, :count).by 1
    duplicate_bike_group = bike.normalized_serial_segments.find_by(segment: bike.serial_normalized_no_space).duplicate_bike_group
    expect(PosRegistrationMatch.last).to have_attributes(bike_id: bike.id, pos_bike_id: pos_bike.id, duplicate_bike_group:,
      status: "pending", bucket: "merge_candidate", review_reasons: [])
    expect(duplicate_bike_group.pos_registration_matches.pluck(:id)).to eq([PosRegistrationMatch.last.id])
  end

  it "keeps the match when deleting the registration removes the group, and takes a rebuilt group on a rerun" do
    perform_for(bike)
    match = PosRegistrationMatch.sole
    bike.update_column(:deleted_at, Time.current)
    BikeJobs::DuplicateBikeFinderJob.new.perform(bike.id)
    expect(match.reload.duplicate_bike_group_id).to be_nil
    bike.update_column(:deleted_at, nil)
    perform_for(bike)
    expect(match.reload.duplicate_bike_group).to be_present
  end

  it "enqueues the owner's email until it's been sent" do
    perform_for(bike)
    expect(EmailJobs::PosRegistrationMatchJob.jobs.map { it["args"] }).to eq([[PosRegistrationMatch.sole.id]])
    notification = Notification.create!(kind: "pos_registration_match", notifiable: PosRegistrationMatch.sole, user:,
      delivery_status: "delivery_failure")
    perform_for(bike)
    expect(EmailJobs::PosRegistrationMatchJob.jobs.size).to eq 2
    notification.update!(delivery_status: "delivery_success")
    perform_for(bike)
    expect(EmailJobs::PosRegistrationMatchJob.jobs.size).to eq 2
  end

  it "doesn't match before the serial is grouped" do
    instance.perform(bike.id)
    expect(PosRegistrationMatch.count).to eq 0
  end

  it "updates a pending match's reasons when it runs again" do
    perform_for(bike)
    FactoryBot.create(:stolen_bike, serial_number:)
    perform_for(bike)
    expect(PosRegistrationMatch.sole).to have_attributes(bucket: "review_candidate", review_reasons: ["stolen_history"])
  end

  # Written because an overlapping run that read the serial before a theft was reported cleared the veto
  it "keeps a recorded stolen veto when a run doesn't see the theft" do
    perform_for(bike)
    PosRegistrationMatch.sole.update!(review_reasons: %w[stolen_history])
    perform_for(bike)
    expect(PosRegistrationMatch.sole).to have_attributes(bucket: "review_candidate", review_reasons: ["stolen_history"])
  end

  it "leaves a match that's no longer pending alone" do
    perform_for(bike)
    PosRegistrationMatch.sole.update!(status: :confirmed)
    FactoryBot.create(:stolen_bike, serial_number:)
    perform_for(bike)
    expect(PosRegistrationMatch.sole).to have_attributes(bucket: "merge_candidate", review_reasons: [])
  end

  context "a second new registration of the pos bike" do
    let(:bike2) do
      FactoryBot.create(:bike, :with_ownership_claimed, user:, manufacturer:, serial_number:, creation_state_origin:, claimed_at: Time.current)
    end

    it "makes both matches review candidates" do
      perform_for(bike)
      perform_for(bike2)
      expect(PosRegistrationMatch.all.map { [it.bike_id, it.bucket, it.review_reasons] })
        .to match_array([bike, bike2].map { [it.id, "review_candidate", ["multiple_registrations"]] })
    end

    it "doesn't count a deleted registration" do
      perform_for(bike)
      bike.update_column(:deleted_at, Time.current)
      perform_for(bike2)
      expect(PosRegistrationMatch.all.map { [it.bike_id, it.bucket, it.review_reasons] })
        .to match_array([bike, bike2].map { [it.id, "merge_candidate", []] })
    end
  end

  context "ascend pos bike registered from the app" do
    let(:pos_bike_factory) { :bike_ascend_pos }
    let(:creation_state_origin) { "api_v3" }

    include_examples "records a match"
  end

  shared_examples "records no match" do
    it "doesn't record a match" do
      perform_for(bike)
      expect(PosRegistrationMatch.count).to eq 0
    end
  end

  shared_examples "records a review candidate" do |review_reasons|
    it "records a review candidate with #{review_reasons.to_sentence}" do
      perform_for(bike)
      expect(PosRegistrationMatch.sole).to have_attributes(pos_bike_id: pos_bike.id, bucket: "review_candidate", review_reasons:)
    end
  end

  context "another manufacturer's bike with the serial is stolen" do
    before { FactoryBot.create(:stolen_bike, serial_number:) }

    include_examples "records a review candidate", ["stolen_history"]

    it "doesn't email" do
      perform_for(bike)
      expect(EmailJobs::PosRegistrationMatchJob.jobs.size).to eq 0
    end
  end

  context "registered from a sticker" do
    let(:creation_state_origin) { "sticker" }

    include_examples "records a match"
  end

  context "a bike with the serial only has stolen status" do
    before { FactoryBot.create(:bike, serial_number:).update_column(:status, "status_stolen") }

    include_examples "records a review candidate", ["stolen_history"]
  end

  context "a bike with the serial only has a current stolen record id" do
    before do
      FactoryBot.create(:bike, serial_number:).update_column(:current_stolen_record_id, FactoryBot.create(:stolen_record).id)
    end

    include_examples "records a review candidate", ["stolen_history"]
  end

  context "another manufacturer's example bike with the serial is stolen" do
    before { FactoryBot.create(:stolen_bike, serial_number:, example: true) }

    include_examples "records a review candidate", ["stolen_history"]
  end

  context "a deleted bike with the serial was stolen and recovered" do
    before do
      deleted_bike = FactoryBot.create(:bike, serial_number:)
      FactoryBot.create(:stolen_record_recovered, bike: deleted_bike)
      deleted_bike.destroy
      expect(deleted_bike.reload).to have_attributes(status: "status_with_owner", current_stolen_record_id: nil, deleted_at: be_present)
    end

    include_examples "records a review candidate", ["stolen_history"]
  end

  context "pos bike registered to another email" do
    let(:pos_owner_email) { "shop-customer@example.com" }

    it "records a match and merges it without asking" do
      perform_for(bike)
      match = PosRegistrationMatch.sole
      expect(match).to have_attributes(pos_bike_id: pos_bike.id, bucket: "merge_candidate", status: "confirmed", different_email?: true)
      expect(BikeJobs::MergePosRegistrationJob.jobs.map { it["args"] }).to eq([[match.id]])
      expect(EmailJobs::PosRegistrationMatchJob.jobs).to be_empty
    end

    context "that another account has claimed" do
      before { pos_bike.current_ownership.update!(user: FactoryBot.create(:user_confirmed), claimed: true) }

      include_examples "records no match"
    end

    context "that has an account, which may be another person's" do
      before { pos_bike.current_ownership.update_column(:user_id, FactoryBot.create(:user_confirmed).id) }

      include_examples "records no match"
    end

    context "with no email, as a phone registration" do
      before { pos_bike.current_ownership.update_column(:owner_email, nil) }

      include_examples "records no match"
    end

    context "that's a phone number" do
      before { pos_bike.current_ownership.update_columns(owner_email: "7183839292", is_phone: true) }

      include_examples "records no match"
    end
  end

  context "pos bike registered to the owner, and another to another email" do
    let!(:other_pos_bike) do
      FactoryBot.create(pos_bike_factory, owner_email: "typo@example.com", manufacturer:, serial_number:, created_at: pos_created_at)
    end

    # The other registration would stop the merge after they said yes
    it "matches only the owner's, for review rather than asking them" do
      perform_for(bike)
      expect(PosRegistrationMatch.sole).to have_attributes(pos_bike_id: pos_bike.id, status: "pending",
        review_reasons: ["multiple_registrations"])
      expect(EmailJobs::PosRegistrationMatchJob.jobs).to be_empty
    end
  end

  context "pos bike registered to an address that delivers to the owner's" do
    let(:user) { FactoryBot.create(:user_confirmed, email: "john.smith@gmail.com") }
    let(:pos_owner_email) { "johnsmith+shop@gmail.com" }

    it "records a match the owner answers" do
      expect(pos_bike.user_id).to be_nil
      perform_for(bike)
      expect(PosRegistrationMatch.sole).to have_attributes(pos_bike_id: pos_bike.id, status: "pending", different_email?: false)
      expect(EmailJobs::PosRegistrationMatchJob.jobs.count).to eq 1
    end
  end

  context "new bike credited to the POS bike's shop, as the register flow does by default" do
    let(:creation_state_origin) { "register_flow_organized" }
    let(:creation_organization) { pos_bike.creation_organization }

    include_examples "records a match"
  end

  context "new bike credited to another organization" do
    let(:creation_state_origin) { "register_flow_organized" }
    let(:creation_organization) { FactoryBot.create(:organization) }

    include_examples "records no match"
  end

  context "new bike marked spam" do
    before { bike.update_column(:likely_spam, true) }

    include_examples "records no match"
  end

  context "pos bike deleted" do
    before { pos_bike.update_column(:deleted_at, Time.current) }

    include_examples "records no match"
  end

  context "pos bike from another manufacturer" do
    before { pos_bike.update_column(:manufacturer_id, FactoryBot.create(:manufacturer).id) }

    include_examples "records no match"
  end

  context "new bike registered through a POS" do
    let(:creation_pos_kind) { "lightspeed_pos" }

    include_examples "records no match"
  end

  context "new bike from a non-customer origin" do
    let(:creation_state_origin) { "bulk_import_worker" }

    include_examples "records no match"
  end

  context "earlier bike not registered through a POS" do
    let(:pos_bike_factory) { :bike_organized }

    include_examples "records no match"
  end

  context "earlier bike registered more than 365 days before" do
    let(:pos_created_at) { Time.current - 366.days }

    include_examples "records no match"
  end

  context "serial shorter than 6 characters" do
    let(:serial_number) { "WTU12" }

    include_examples "records no match"
  end

  context "multiple earlier pos bikes" do
    let!(:pos_bike2) { FactoryBot.create(:bike_lightspeed_pos, owner_email: user.email, manufacturer:, serial_number:, created_at: pos_created_at) }

    it "records a review candidate for each" do
      perform_for(bike)
      expect(PosRegistrationMatch.all.map { [it.pos_bike_id, it.bucket, it.review_reasons] })
        .to match_array([pos_bike, pos_bike2].map { [it.id, "review_candidate", ["multiple_pos_bikes"]] })
    end
  end

  context "serial is a part number" do
    let(:serial_number) { "SM-BBR60" }

    include_examples "records a review candidate", ["not_a_serial"]
  end

  context "serial is a standards marking" do
    let(:serial_number) { "ISO 4210" }

    include_examples "records a review candidate", ["not_a_serial"]
  end

  context "stolen serial that's also a part number" do
    let(:serial_number) { "SM-BBR60" }
    before { FactoryBot.create(:stolen_bike, serial_number:) }

    include_examples "records a review candidate", ["stolen_history", "not_a_serial"]
  end

  context "pos bike transferred to the owner" do
    let(:pos_owner_email) { "shop-customer@example.com" }
    before do
      BikeServices::OwnershipTransferer.find_or_create(pos_bike, updator: pos_bike.creator, new_owner_email: user.email)
      expect(pos_bike.reload.current_ownership.user_id).to eq user.id
    end

    include_examples "records no match"
  end

  context "pos bike impounded" do
    before { FactoryBot.create(:impound_record, bike: pos_bike) }

    include_examples "records a review candidate", ["impounded"]
  end

  context "new bike with a marketplace listing" do
    before { FactoryBot.create(:marketplace_listing, item: bike) }

    include_examples "records a review candidate", ["marketplace_listing"]
  end

  context "pos bike version with a marketplace listing" do
    before { FactoryBot.create(:marketplace_listing, item: FactoryBot.create(:bike_version, bike: pos_bike)) }

    include_examples "records a review candidate", ["marketplace_listing", "bike_versions"]
  end

  context "deleted pos bike version with a marketplace listing" do
    before do
      bike_version = FactoryBot.create(:bike_version, bike: pos_bike)
      FactoryBot.create(:marketplace_listing, item: bike_version)
      bike_version.update_column(:deleted_at, Time.current)
    end

    include_examples "records a review candidate", ["marketplace_listing", "bike_versions"]
  end
end
