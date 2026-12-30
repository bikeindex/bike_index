class RecordOfficerLookupJob < ApplicationJob
  sidekiq_options queue: "droppable", retry: 1

  # Each step of a lookup sets only its own columns, so steps that run out of order don't undo each other
  def perform(uuid, attributes)
    OfficerLookup.upsert(attributes.merge("uuid" => uuid), unique_by: :uuid)
  end
end
