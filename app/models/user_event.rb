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
  KIND_ENUM = {
    registration_view: 0,
    sticker_scan: 1,
    organization_message: 2,
    stolen_notification: 3,
    parking_notification: 4,
    hot_sheet_view: 5,
    export: 6,
    impound_update: 7
  }.freeze

  enum :kind, KIND_ENUM

  belongs_to :user
  belongs_to :organization
  belongs_to :bike

  validates_presence_of :kind, :user_id
end
