# frozen_string_literal: true

# Undoes a POS registration merge from what BikeJobs::MergePosRegistrationJob kept in the match's merge_record: the
# owner's registration is restored, what moved goes back to it, and the shop's registration and its ownership take
# their values from before. For a merge that was wrong, from the console: PosRegistrationMatch.find(id).unmerge!
# Edits to the shop's registration since the merge are replaced; rows added to it since stay with it
module BikeJobs
  class UnmergePosRegistrationJob < ApplicationJob
    sidekiq_options queue: "high_priority", retry: false

    class Error < StandardError; end

    def perform(pos_registration_match_id)
      match = PosRegistrationMatch.find(pos_registration_match_id)
      bike_ids = [match.bike_id, match.pos_bike_id]
      ActiveRecord::Base.transaction do
        # Locked in the order the merge locks them
        Ownership.where(bike_id: bike_ids).order(:id).lock.pluck(:id)
        Bike.unscoped.where(id: bike_ids).order(:id).lock.pluck(:id)
        match.reload
        raise Error, "Match #{match.id} isn't merged" unless match.merged?
        raise Error, "Match #{match.id} was merged before merges were recorded" if match.merge_record.blank?

        unmerge(match, match.merge_record)
        match.update!(status: :declined, merge_record: match.merge_record.merge("unmerged_at" => Time.current.to_i))
      end

      Bike.unscoped.find(match.bike_id).create_normalized_serial_segments
      DuplicateBikeFinderJob.perform_async(match.bike_id)
      bike_ids.each { CallbackJobs::AfterBikeSaveJob.perform_async(it) }
      match
    end

    private

    def unmerge(match, record)
      bike = Bike.unscoped.find(match.bike_id)
      pos_bike = Bike.unscoped.find(match.pos_bike_id)
      pos_ownership = Ownership.find(record.dig("pos_ownership", "id"))
      # A transfer since would be undone too, so it's for an admin to sort out
      if pos_bike.current_ownership_id != pos_ownership.id
        raise Error, "The shop's registration (#{pos_bike.id}) was transferred after the merge"
      end

      bike.update_columns(deleted_at: nil)
      # Last changed first, so a row changed twice ends with its first before
      record["changes"].reverse_each { table_model(it["table"]).where(id: it["id"]).update_all(it["before"]) }
      pos_ownership.update_columns(record["pos_ownership"].slice(*Ownership.column_names).except("id"))
      pos_bike.update_columns(record["pos_bike"].slice(*Bike.column_names).except("id"))
      restore_vehicle_specifications(pos_bike, record["vehicle_specifications"])
      record["created"].each { |table, ids| table_model(table).where(id: ids).delete_all }
    end

    # The owner's was deleted by the merge, and the shop's took its values
    def restore_vehicle_specifications(pos_bike, specifications)
      VehicleSpecification.create!(specifications["bike"]) if specifications["bike"].present?
      if specifications["pos_bike"].present?
        VehicleSpecification.find(specifications.dig("pos_bike", "id")).update_columns(specifications["pos_bike"].except("id"))
      else
        VehicleSpecification.where(bike_obj: pos_bike).delete_all
      end
    end

    # Writes the recorded values as they are, without a model's scopes or callbacks
    def table_model(table)
      @table_models ||= {}
      @table_models[table] ||= Class.new(ApplicationRecord) { self.table_name = table }
    end
  end
end
