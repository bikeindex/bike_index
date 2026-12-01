class CreateUserEventJob < ApplicationJob
  # A reload, or the redirect back after acting on the page, isn't another look at the bike
  VIEW_DEDUPE_PERIOD = 1.hour

  sidekiq_options queue: "droppable", retry: 1

  def perform(kind, user_id, organization_id, bike_id, timestamp)
    created_at = Time.at(timestamp)
    return if kind == "registration_view" && UserEvent.registration_view
      .where(user_id:, bike_id:, created_at: (created_at - VIEW_DEDUPE_PERIOD)..created_at).exists?

    UserEvent.create!(kind:, user_id:, organization_id:, bike_id:, created_at:, updated_at: created_at)
  end
end
