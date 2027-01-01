# == Schema Information
#
# Table name: pos_registration_matches
# Database name: primary
#
#  id                      :bigint           not null, primary key
#  merge_record            :jsonb
#  merged_at               :datetime
#  review_reasons          :text             default([]), not null, is an Array
#  status                  :integer          default("pending"), not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  bike_id                 :bigint           not null
#  duplicate_bike_group_id :bigint
#  merger_id               :bigint
#  pos_bike_id             :bigint           not null
#
# Indexes
#
#  index_pos_registration_matches_on_bike_id_and_pos_bike_id  (bike_id,pos_bike_id) UNIQUE
#  index_pos_registration_matches_on_duplicate_bike_group_id  (duplicate_bike_group_id)
#  index_pos_registration_matches_on_merger_id                (merger_id)
#  index_pos_registration_matches_on_pos_bike_id              (pos_bike_id)
#
# A new self-registration of a bike a shop's POS registered to the same owner, or to an email that isn't
# theirs: a pair within the whole-serial DuplicateBikeGroup, recorded by BikeJobs::PosRegistrationMatchFinderJob.
# merge_record is what BikeJobs::MergePosRegistrationJob moved and replaced, so a merge can be undone
class PosRegistrationMatch < ApplicationRecord
  STATUS_ENUM = {pending: 0, confirmed: 1, declined: 2, merged: 3}.freeze
  BUCKETS = %w[merge_candidate review_candidate].freeze
  REVIEW_REASONS = {
    "stolen_history" => "Stolen history on the serial",
    "multiple_pos_bikes" => "More than one POS registration matches",
    "multiple_registrations" => "Another registration has the serial",
    "impounded" => "A registration was impounded",
    "marketplace_listing" => "A registration has a marketplace listing",
    "bike_versions" => "A registration has versions",
    "not_a_serial" => "Serial is a part number, placeholder or standards marking",
    "changed_since_confirmed" => "A registration was edited, removed or transferred before the merge"
  }.freeze

  enum :status, STATUS_ENUM

  belongs_to :duplicate_bike_group
  # Merged matches have a deleted bike, and POS bikes are often hidden. Drops Bike.current from the default
  # scope but keeps its includes, which the admin table reads
  belongs_to :bike, -> { unscope(:order, where: Bike::CURRENT_ATTRIBUTES.keys) }
  belongs_to :pos_bike, -> { unscope(:order, where: Bike::CURRENT_ATTRIBUTES.keys) }, class_name: "Bike"
  # Who said to merge them
  belongs_to :merger, class_name: "User"

  validates_presence_of :bike_id, :pos_bike_id

  scope :merge_candidate, -> { where(review_reasons: []) }
  scope :review_candidate, -> { where.not(review_reasons: []) }
  scope :admin_table_includes, -> { includes(:pos_bike, :merger, bike: {current_ownership: :user}) }
  scope :with_review_reason, ->(reason) { where("review_reasons @> ARRAY[?]::text[]", reason) }

  class << self
    # Stolen history counts any manufacturer's bike with either serial, including deleted and example ones
    def review_reasons_for(bike, pos_bike)
      serial = bike.serial_normalized_no_space
      serials = [serial, pos_bike.serial_normalized_no_space].uniq
      bike_ids = [bike.id, pos_bike.id]
      versions = BikeVersion.unscoped.where(bike_id: bike_ids)
      listings = MarketplaceListing.where(item_type: "Bike", item_id: bike_ids)
        .or(MarketplaceListing.where(item_type: "BikeVersion", item_id: versions.select(:id)))
      # A standards marking is printed on many frames, so it's checked as entered
      not_a_serial = BikeDuplicatesServices::Cues.not_a_serial(serial,
        manufacturer_names: BikeDuplicatesServices::Cues.fetch_manufacturer_name_serials) ||
        BikeDuplicatesServices::Cues.standard_marking([bike.serial_number, pos_bike.serial_number])
      ordered_reasons([("stolen_history" if BikeDuplicatesServices::Finder.stolen_serials?(serials)),
        ("impounded" if ImpoundRecord.where(bike_id: bike_ids).exists?),
        ("marketplace_listing" if listings.exists?),
        ("bike_versions" if versions.exists?), ("not_a_serial" if not_a_serial)].compact)
    end

    def ordered_reasons(reasons) = REVIEW_REASONS.keys & reasons

    # Other registrations matched to the same POS registration, which an admin should sort out: live ones, and
    # merged ones, since a registration whose match was recorded after the merge is a third
    def other_registration_matches(bike_id:, pos_bike_id:)
      where(pos_bike_id:).where.not(bike_id:).and(where(bike_id: Bike.current_with_user_hidden.select(:id)).or(merged))
    end

    def involving_bike_ids(bike_ids) = where(bike_id: bike_ids).or(where(pos_bike_id: bike_ids))

    def other_registrations?(bike, pos_bike)
      other_registration_matches(bike_id: bike.id, pos_bike_id: pos_bike.id).exists? ||
        other_serial_registrations?(bike, except_ids: [bike.id, pos_bike.id])
    end

    # Matched or not, such as a second POS registration the shop sent to another email. Through serial segments, since
    # bikes has no index for a manufacturer's serial
    def other_serial_registrations?(bike, except_ids:)
      BikeDuplicatesServices::Finder.serial_bikes(bike).where.not(id: except_ids)
        .where(id: NormalizedSerialSegment.where(segment: bike.serial_normalized_no_space).select(:bike_id)).exists?
    end

    # The registration a deleted one was merged into, so its links still go somewhere
    def merged_into(bike) = bike.deleted? ? merged.find_by(bike_id: bike.id)&.pos_bike : nil
  end

  def merge_candidate? = review_reasons.none?

  def different_email? = !owners_pos_registration?

  # After a merge without asking, the email the shop used, if its registration would have been emailed
  def merged_from_email
    return nil unless merged? && merger_id.nil? && merge_record&.dig("pos_send_email")

    merge_record.dig("pos_ownership", "owner_email")
  end

  # The shop's registration as it was before the merge, so the email the shop used isn't told what the owner entered
  def pos_bike_before_merge
    return pos_bike if merge_record.blank?

    Bike.new(merge_record["pos_bike"].slice("year", "manufacturer_id", "mnfg_name", "frame_model", "cycle_type"))
  end

  # The owner said yes, or it's another email's, and BikeJobs::MergePosRegistrationJob hasn't run yet
  def merging? = confirmed? && merge_candidate?

  # Whether the owner can still be asked, or another email's merged
  def confirmable? = pending? && mergeable?

  # Still the same bike (an edited serial or manufacturer could otherwise slip past the stolen veto), both live,
  # and both theirs - or the shop's still with its first owner, unclaimed and not sent to another account
  def mergeable?
    merge_candidate? && [bike, pos_bike].all? { it&.current_with_user_hidden? } && bike.user.present? &&
      (bike.user_id == pos_bike.user_id || unclaimed_pos_registration?) &&
      bike.serial_normalized_no_space == pos_bike.serial_normalized_no_space && bike.manufacturer_id == pos_bike.manufacturer_id
  end

  # The owner's answer (merge is true or false), while they can still give one. Returns whether it was recorded.
  # A yes is rechecked and merged by BikeJobs::MergePosRegistrationJob
  def answer!(user:, merge:)
    recorded = with_lock do
      next false unless merge.in?([true, false]) && confirmable? && bike.user_id == user&.id
      # Another registration since they were asked would stop the merge, so they aren't told it's combining
      if merge && self.class.other_registrations?(bike, pos_bike)
        add_review_reasons!(["multiple_registrations"])
        next false
      end

      merge ? update!(status: :confirmed, merger: user) : update!(status: :declined)
    end
    # After the lock's transaction commits, so the job finds the match confirmed
    BikeJobs::MergePosRegistrationJob.perform_async(id) if recorded && merge
    recorded
  end

  # The owner registering the same bike is enough. Returns whether it's merging
  def merge_without_asking!
    recorded = with_lock { confirmable? && different_email? && update!(status: :confirmed) }
    BikeJobs::MergePosRegistrationJob.perform_async(id) if recorded
    recorded
  end

  # Reasons are only added, so a recorded stolen veto is never cleared
  def add_review_reasons!(reasons, **attributes)
    update!(review_reasons: self.class.ordered_reasons(review_reasons + reasons), **attributes)
  end

  def bucket = merge_candidate? ? "merge_candidate" : "review_candidate"

  private

  # The shop registered it to the owner's account, or to an address that delivers to one of its emails
  def owners_pos_registration?
    return true if bike.user_id.present? && bike.user_id == pos_bike.user_id

    mailbox = EmailNormalizer.mailbox(pos_bike.current_ownership&.owner_email)
    mailbox.present? && !pos_bike.claimed? && bike.user.present? &&
      bike.user.own_emails.any? { EmailNormalizer.mailbox(it) == mailbox }
  end

  # Not a phone registration, and not sent to an email with an account, which may be another person's. Includes an
  # account still confirming, whose ownerships and emails are set after it's saved
  def unclaimed_pos_registration?
    pos_ownership = pos_bike.current_ownership
    pos_ownership&.initial? && !pos_ownership.claimed? && pos_ownership.user_id.nil? && !pos_ownership.phone_registration? &&
      bike.current_ownership&.initial? && [nil, bike.user_id].include?(User.fuzzy_confirmed_or_unconfirmed_email_find(pos_ownership.owner_email)&.id)
  end
end
