# == Schema Information
#
# Table name: user_events
# Database name: analytics
#
#  id              :bigint           not null, primary key
#  kind            :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  bike_id         :bigint
#  organization_id :bigint
#  user_id         :bigint
#
# Indexes
#
#  index_user_events_on_bike_id          (bike_id)
#  index_user_events_on_created_at       (created_at)
#  index_user_events_on_organization_id  (organization_id)
#  index_user_events_on_user_id          (user_id)
#
class UserEvent < AnalyticsRecord
  # Only actions that leave no record of their own - a parking notification or an export is already one
  KIND_ENUM = {
    registration_view: 0,
    sticker_scan: 1,
    hot_sheet_view: 2,
    out_of_organization_phone_reveal: 3
  }.freeze

  KIND_HUMANIZED = {
    "registration_view" => "Reg view",
    "out_of_organization_phone_reveal" => "Non-org phone reveal"
  }.freeze

  enum :kind, KIND_ENUM

  belongs_to :user
  belongs_to :organization
  belongs_to :bike

  validates_presence_of :kind, :user_id

  def self.kind_humanized(kind)
    KIND_HUMANIZED[kind.to_s] || kind.to_s.humanize
  end
end
