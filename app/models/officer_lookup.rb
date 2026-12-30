# == Schema Information
#
# Table name: officer_lookups
# Database name: analytics
#
#  id                 :bigint           not null, primary key
#  answers            :jsonb
#  city               :string
#  entry_method       :integer
#  manufacturer_class :string
#  mismatch           :boolean          default(FALSE), not null
#  mismatch_reasons   :string           default([]), not null, is an Array
#  no_label           :boolean          default(FALSE), not null
#  qr_host            :string
#  region             :string
#  result_class       :string
#  search_text        :string
#  sent_to_bikebook   :boolean          default(FALSE), not null
#  serial_checked     :boolean          default(FALSE), not null
#  stolen_match       :boolean          default(FALSE), not null
#  uuid               :uuid             not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  bikebook_model_id  :string
#  organization_id    :bigint
#  user_id            :bigint
#
# Indexes
#
#  index_officer_lookups_on_bikebook_model_id  (bikebook_model_id)
#  index_officer_lookups_on_created_at         (created_at)
#  index_officer_lookups_on_organization_id    (organization_id)
#  index_officer_lookups_on_user_id            (user_id)
#  index_officer_lookups_on_uuid               (uuid) UNIQUE
#
# Each bike identified on /identify, for a partner's report of how its staff use it. Never a serial, a registry
# match, anything about the rider or owner, or a place finer than the city. search_text is only what was typed for
# a model Bike Book doesn't have, and qr_host only the host of a code that wasn't a Bike Index sticker.
# One row per lookup: the page's uuid keys it, so a reload, a registry check or a send to Bike Book updates it
class OfficerLookup < AnalyticsRecord
  ENTRY_METHOD_ENUM = {model_search: 0, qr_bike_index: 1, qr_other: 2, questions_only: 3}.freeze

  enum :entry_method, ENTRY_METHOD_ENUM

  belongs_to :organization
  belongs_to :user
end
