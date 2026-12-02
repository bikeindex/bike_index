# frozen_string_literal: true

# == Schema Information
#
# Table name: suspicious_duplicates
# Database name: primary
#
#  id             :bigint           not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  bike_id        :bigint
#  confirmer_id   :bigint
#  stolen_bike_id :bigint
#  user_id        :bigint
#
# Indexes
#
#  index_suspicious_duplicates_on_bike_id                     (bike_id)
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

  after_commit :hide_bike, on: :create

  # A stolen or impounded record, of the same manufacturer and serial
  def self.stolen_or_impounded?(bike)
    bike.status_stolen? || bike.status_impounded? || StolenRecord.unscoped.where(bike_id: bike.id).exists? ||
      ImpoundRecord.where(bike_id: bike.id).exists?
  end

  private

  def stolen_and_not
    return if bike.blank? || stolen_bike.blank?

    errors.add(:stolen_bike, "isn't stolen or impounded") unless self.class.stolen_or_impounded?(stolen_bike)
    errors.add(:bike, "is stolen or impounded too") if self.class.stolen_or_impounded?(bike)
    unless bike.manufacturer_id == stolen_bike.manufacturer_id && bike.serial_normalized_no_space.present? &&
        bike.serial_normalized_no_space == stolen_bike.serial_normalized_no_space
      errors.add(:bike, "doesn't have the same manufacturer and serial")
    end
  end

  def hide_bike
    bike.update(marked_user_hidden: true)
    EmailJobs::SuspiciousDuplicateJob.perform_async(id)
  end
end
