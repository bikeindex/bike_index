class CreateUserEventJob < ApplicationJob
  # A reload, or the redirect back after acting on the page, isn't another look
  DEDUPED_KINDS = %w[registration_view hot_sheet_view out_of_organization_phone_reveal].freeze
  DEDUPE_PERIOD = 1.hour

  sidekiq_options queue: "droppable", retry: 1

  def perform(kind, user_id, organization_id, bike_id, timestamp)
    created_at = Time.at(timestamp)
    return if DEDUPED_KINDS.include?(kind) && UserEvent
      .where(kind:, user_id:, organization_id:, bike_id:, created_at: (created_at - DEDUPE_PERIOD)..created_at).exists?

    UserEvent.create!(kind:, user_id:, organization_id:, bike_id:, created_at:, updated_at: created_at)
  end
end
