# == Schema Information
#
# Table name: impound_configurations
# Database name: primary
#
#  id                      :bigint           not null, primary key
#  bulk_import_view        :boolean          default(FALSE)
#  display_id_next_integer :integer
#  display_id_prefix       :string
#  email                   :string
#  expiration_period_days  :integer
#  public_view             :boolean          default(FALSE)
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  organization_id         :bigint
#
class ImpoundConfiguration < ApplicationRecord
  belongs_to :organization
  has_many :impound_records, through: :organization

  validates :organization_id, presence: true, uniqueness: true

  before_validation :set_calculated_attributes

  after_commit :update_organization

  scope :expiration, -> { where.not(expiration_period_days: nil) }

  def expiration?
    expiration_period_days.present?
  end

  # Keyed by every prefix that's been used, "" for none. A blank prefix's display_id
  # is the bare integer either way, so nil and "" share a sequence
  def next_display_id_integers
    ImpoundRecord.where(organization_id:).where.not(display_id_integer: nil)
      .group("COALESCE(display_id_prefix, '')").maximum(:display_id_integer).transform_values { it + 1 }
  end

  def calculated_display_id_next
    "#{display_id_prefix}#{calculated_display_id_next_integer}"
  end

  # TODO: display_id_next_integer input needs to be validated
  # currently, in ProcessImpoundUpdatesJob it's removed if it's been used
  def calculated_display_id_next_integer(next_integers = next_display_id_integers)
    display_id_next_integer || next_integers.fetch(display_id_prefix.to_s, 1)
  end

  def set_calculated_attributes
    self.display_id_prefix = nil if display_id_prefix.blank?
    self.email = nil if email.blank?
    self.expiration_period_days = nil unless expiration_period_days.present? && expiration_period_days > 0
    unless bulk_import_view
      self.bulk_import_view = false # should set based off whether there are any bulk imports, and not turn off once on
    end
  end

  # Bump organization to update enabled slugs
  def update_organization
    organization&.update(updated_at: Time.current)
  end

  def expired_before
    Time.current - expiration_period_days.days
  end

  def impound_records_to_expire
    return ImpoundRecord.none unless expiration?

    impound_records.active.where("impound_records.created_at < ?", expired_before)
  end
end
