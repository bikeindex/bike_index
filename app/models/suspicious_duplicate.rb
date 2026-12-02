# frozen_string_literal: true

# == Schema Information
#
# Table name: suspicious_duplicates
# Database name: primary
#
#  id             :bigint           not null, primary key
#  evidence       :jsonb
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  bike_id        :bigint
#  confirmer_id   :bigint
#  stolen_bike_id :bigint
#  user_id        :bigint
#
# Indexes
#
#  index_suspicious_duplicates_on_bike_id_and_stolen_bike_id  (bike_id,stolen_bike_id) UNIQUE
#  index_suspicious_duplicates_on_stolen_bike_id              (stolen_bike_id)
#  index_suspicious_duplicates_on_user_id                     (user_id)
#
# A registration an admin confirmed is likely of a bike that was reported stolen or impounded, under another
# account. The registration is hidden, and it and its owner's account can't be deleted, so the evidence stays
class SuspiciousDuplicate < ApplicationRecord
  belongs_to :bike, -> { unscope(:order, where: Bike::CURRENT_ATTRIBUTES.keys) }
  belongs_to :stolen_bike, -> { unscope(:order, where: Bike::CURRENT_ATTRIBUTES.keys) }, class_name: "Bike"
  belongs_to :user
  belongs_to :confirmer, class_name: "User"

  validates_presence_of :bike_id, :stolen_bike_id, :confirmer_id
  validates_uniqueness_of :stolen_bike_id, scope: :bike_id
  validate :stolen_and_not, on: :create

  before_create :set_evidence
  after_create :hide_bike
  after_create_commit :email_owner
  after_destroy_commit :restore_visibility

  # Stolen or impounded now, or ever
  def self.stolen_or_impounded?(bike)
    bike.status_stolen? || bike.status_impounded? || StolenRecord.unscoped.where(bike_id: bike.id).exists? ||
      ImpoundRecord.where(bike_id: bike.id).exists?
  end

  private

  def stolen_and_not
    return if bike.blank? || stolen_bike.blank?

    errors.add(:stolen_bike, "isn't stolen or impounded") unless self.class.stolen_or_impounded?(stolen_bike)
    errors.add(:bike, "is stolen or impounded too") if self.class.stolen_or_impounded?(bike)
    if bike.owner_email == stolen_bike.owner_email || (bike.user_id.present? && bike.user_id == stolen_bike.user_id)
      errors.add(:bike, "has the same owner")
    end
    unless bike.manufacturer_id == stolen_bike.manufacturer_id && bike.serial_normalized_no_space.present? &&
        bike.serial_normalized_no_space == stolen_bike.serial_normalized_no_space
      errors.add(:bike, "doesn't have the same manufacturer and serial")
    end
  end

  # Who the registration was with, as it was confirmed, in case they change or remove it
  def set_evidence
    owner = bike.user
    self.evidence = {"owner_email" => bike.owner_email, "user_hidden" => bike.user_hidden,
                     "registration_info" => bike.current_ownership&.registration_info,
                     "owner_name" => owner&.name, "emails" => owner&.user_emails&.pluck(:email),
                     "phones" => owner&.user_phones&.pluck(:phone), "public_image_ids" => bike.public_images.pluck(:id)}
  end

  # Hidden with the hold, whether or not it has a current ownership
  def hide_bike
    bike.update_columns(user_hidden: true)
    bike.current_ownership&.update_columns(user_hidden: true)
  end

  def email_owner = EmailJobs::SuspiciousDuplicateJob.perform_async(id)

  # Unhidden only if it wasn't hidden before, and no other hold remains
  def restore_visibility
    return if evidence&.dig("user_hidden") || bike.suspicious_duplicates.any?

    bike.update(marked_user_unhidden: true)
  end
end
