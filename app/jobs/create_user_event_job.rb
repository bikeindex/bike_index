class CreateUserEventJob < ApplicationJob
  sidekiq_options queue: "droppable", retry: 1

  def perform(kind, user_id, organization_id, bike_id, timestamp)
    created_at = Time.at(timestamp)
    UserEvent.create!(kind:, user_id:, organization_id:, bike_id:, created_at:, updated_at: created_at)
  end
end
