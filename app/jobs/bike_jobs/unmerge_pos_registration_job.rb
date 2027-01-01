# frozen_string_literal: true

# Edits since to the shop's registration's merged columns are overwritten; rows added to it since stay with it
module BikeJobs
  class UnmergePosRegistrationJob < ApplicationJob
    # What the merge's ownership update and its callbacks change
    OWNERSHIP_COLUMNS = %w[claimed claimed_at token user_id owner_email owner_name registration_info address_record_id
      user_hidden].freeze
    BIKE_COLUMNS = (BikeJobs::MergePosRegistrationJob::OWNER_ATTRIBUTES + %w[owner_email address_record_id address_set_manually latitude longitude user_hidden status]).freeze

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

        unmerge(match)
        match.update!(status: :declined, merge_record: match.merge_record.merge("unmerged_at" => Time.current.to_i))
      end

      bike = Bike.unscoped.find(match.bike_id)
      bike.create_normalized_serial_segments
      # The restored rows include the account's alerts, which update_all doesn't refresh
      UserAlert.refresh_alert_slugs(bike.user) if bike.user.present?
      # update_columns skipped the callbacks that calculate cached_data and all_description
      bike_ids.each { CallbackJobs::AfterBikeSaveJob.perform_async(it, false, true) }
      match
    end

    private

    def unmerge(match)
      record = match.merge_record
      bike = Bike.unscoped.find(match.bike_id)
      pos_bike = Bike.unscoped.find(match.pos_bike_id)
      pos_ownership = Ownership.find(record.dig("pos_ownership", "id"))
      # Restoring the values from before would undo a transfer. Any ownership after the merge's, so one still being
      # created counts
      if Ownership.where(bike_id: pos_bike.id).where("id > ?", pos_ownership.id).exists?
        raise Error, "The shop's registration (#{pos_bike.id}) was transferred after the merge"
      end
      # The merge refuses a stolen bike, so this was marked stolen since, even if it's been recovered
      if StolenRecord.current_and_not.where(bike_id: [bike.id, pos_bike.id]).exists?
        raise Error, "Match #{match.id}'s bike was marked stolen after the merge"
      end
      # Without what each row was left as, a row changed since can't be told apart
      raise Error, "Match #{match.id}'s merge record is too old to undo" if record["changes"].any? { it["after"].nil? }

      # Locked, so a row can't change between this check and the restore
      changed = record["changes"].reject { table_model(it["table"]).where(id: it["id"]).where(it["after"]).lock.pluck(:id).any? }
      raise Error, "Changed since the merge: #{changed.map { "#{it["table"]} #{it["id"]}" }.join(", ")}" if changed.any?

      bike.restore
      # Last changed first, so a row changed twice ends with its first before
      record["changes"].reverse_each { table_model(it["table"]).where(id: it["id"]).update_all(it["before"]) }
      pos_ownership.update_columns(record["pos_ownership"].slice(*OWNERSHIP_COLUMNS))
      paint_ids = [bike.paint_id, pos_bike.paint_id, record.dig("pos_bike", "paint_id")]
      # Its status too, or the owner's parking notice leaves it abandoned for good. AfterBikeSaveJob recalculates it
      pos_bike.update_columns(record["pos_bike"].slice(*BIKE_COLUMNS))
      # update_columns skips the counter cache. Not reset_counters, whose scope leaves out hidden bikes
      paint_ids.compact.uniq.each do |paint_id|
        Paint.where(id: paint_id).update_all(bikes_count: Bike.unscoped.where(paint_id:, deleted_at: nil).count)
      end
      restore_vehicle_specifications(record["vehicle_specifications"])
      record["created"].each { |table, ids| table_model(table).where(id: ids).delete_all }
      remove_organization_access(match, bike, pos_bike)
    end

    # The merge deleted the owner's and overwrote the shop's, or created one that record["created"] removes
    def restore_vehicle_specifications(specifications)
      VehicleSpecification.create!(specifications["bike"]) if specifications["bike"].present?
      return if specifications["pos_bike"].blank?

      VehicleSpecification.find(specifications.dig("pos_bike", "id")).update_columns(specifications["pos_bike"].except("id"))
    end

    # AfterBikeSaveJob gives the owner's account the shop's registration organizations, which can see every bike on
    # it, and add the account's other bikes to them
    def remove_organization_access(match, bike, pos_bike)
      account_bike_ids = Ownership.current.where(user_id: bike.user_id).where.not(bike_id: pos_bike.id).select(:bike_id)
      access = UserRegistrationOrganization.where(user_id: bike.user_id, created_at: match.merged_at..)
        .where(organization_id: BikeOrganization.where(bike_id: pos_bike.id).select(:organization_id))
        .where.not(organization_id: BikeOrganization.where(bike_id: bike.id).select(:organization_id))
        # Another registration from the shop gives its access too
        .where.not(organization_id: Ownership.where(bike_id: account_bike_ids).where.not(organization_id: nil).select(:organization_id))
      # Only access to all the account's bikes added memberships
      organization_ids = access.where(all_bikes: true).pluck(:organization_id)
      # Not all_bikes first, or committing the destroy adds the account's bikes to the organization again
      access.each { it.update_columns(all_bikes: false) && it.destroy! }
      BikeOrganization.where(organization_id: organization_ids, created_at: match.merged_at.., bike_id: account_bike_ids).destroy_all
    end

    # Writes the recorded values as they are, without a model's scopes or callbacks
    def table_model(table)
      @table_models ||= {}
      @table_models[table] ||= Class.new(ApplicationRecord) { self.table_name = table }
    end
  end
end
