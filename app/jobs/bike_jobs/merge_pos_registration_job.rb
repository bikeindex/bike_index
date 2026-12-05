# frozen_string_literal: true

# Merges the owner's registration into the shop's POS registration, which stays since it carries the shop and the
# sale. It takes what the owner added and their account; theirs is deleted.
# Like UserJobs::MergeAdditionalEmailJob, everything pointing at the deleted registration is moved or listed here
module BikeJobs
  class MergePosRegistrationJob < ApplicationJob
    sidekiq_options queue: "high_priority"

    # What the owner entered replaces the shop's, blank or not
    OWNER_ATTRIBUTES = %w[name description frame_model year cycle_type propulsion_type primary_frame_color_id
      secondary_frame_color_id tertiary_frame_color_id paint_id frame_material handlebar_type
      front_wheel_size_id rear_wheel_size_id front_tire_narrow rear_tire_narrow front_gear_type_id rear_gear_type_id
      belt_drive coaster_brake number_of_seats primary_activity_id extra_registration_number video_embed
      frame_size frame_size_number frame_size_unit].freeze

    # Moved over whole
    MOVED_MODELS = [BikeStickerUpdate, Component, CustomerContact, EducationCourseAcknowledgment, GraduatedNotification,
      Notification, OrganizationMessage, ParkingNotification, StolenBikeListing, StolenNotification].freeze
    # Other columns that can point at a bike, moved below
    MERGED_COLUMNS = %w[address_records.bike_id b_params.created_bike_id bike_organization_notes.bike_id
      bike_organizations.bike_id bike_stickers.bike_id graduated_notifications.primary_bike_id
      impound_claims.bike_submitting_id public_images.imageable_id sales.item_id strava_gears.item_id
      vehicle_specifications.bike_obj_id].freeze
    # Columns that can point at a bike, left on the deleted registration
    LEFT_COLUMNS = {
      "ownerships.bike_id" => "the POS registration's ownership takes the owner's registration info",
      "normalized_serial_segments.bike_id" => "removed by DuplicateBikeFinderJob once the registration is deleted",
      "user_alerts.bike_id" => "resolved, since the registration is gone",
      "pos_registration_matches.bike_id" => "the record of the merge",
      "pos_registration_matches.pos_bike_id" => "the owner's registration isn't a POS one",
      "bike_stickers.previous_bike_id" => "where a sticker was before, like a re-claim records",
      "stolen_records.bike_id" => "stolen history is a review reason, so there's none",
      "theft_alerts.bike_id" => "these need a stolen record, which is a review reason",
      "impound_records.bike_id" => "a review reason",
      "impound_claims.bike_claimed_id" => "the impounded bike, which is a review reason",
      "bike_versions.bike_id" => "a review reason",
      "marketplace_listings.item_id" => "a review reason",
      "notifications.notifiable_id" => "never a bike",
      "user_alerts.alertable_id" => "never a bike",
      "user_events.bike_id" => "which registration was looked at, so it stays on that one"
    }.freeze

    def perform(pos_registration_match_id)
      match = PosRegistrationMatch.find_by_id(pos_registration_match_id)
      return unless match&.merging?

      merged = ActiveRecord::Base.transaction do
        # Ownerships before bikes, the order saving an ownership takes them in, since it touches its bike. With the
        # POS bike locked, as the finder locks it, a new registration of it either is seen here or sees this merge
        bike_ids = [match.bike_id, match.pos_bike_id]
        Ownership.current.where(bike_id: bike_ids).order(:id).lock.pluck(:id)
        Bike.unscoped.where(id: bike_ids).order(:id).lock.pluck(:id)
        match.reload
        next false unless match.merging?

        # A transfer's new ownership is current before its bike points to it. Read after the bike locks, so one that
        # committed while this waited is seen
        transferring = Ownership.current.where(bike_id: bike_ids).order(:id).pluck(:id) !=
          [match.bike, match.pos_bike].filter_map { it&.current_ownership_id }.sort
        # Rechecked, since a theft, an edit, a transfer or another registration can come after the owner's answer
        reasons = if match.mergeable? && !transferring
          PosRegistrationMatch.review_reasons_for(match.bike, match.pos_bike).presence ||
            (PosRegistrationMatch.other_registrations?(match.bike, match.pos_bike) ? ["multiple_registrations"] : [])
        else
          ["changed_since_confirmed"]
        end
        match.add_review_reasons!(reasons)
        next false unless match.merge_candidate?

        match.update!(status: :merged, merged_at: Time.current, merge_record: merge(match.bike, match.pos_bike, match.different_email?))
      end
      return unless merged

      [match.bike_id, match.pos_bike_id].each { CallbackJobs::AfterBikeSaveJob.perform_async(it) }
      EmailJobs::PosRegistrationMergedJob.perform_async(match.id) if match.merged_from_email.present?
    end

    private

    # Returns what an undo needs
    def merge(bike, pos_bike, different_email)
      @changes = []
      @created = Hash.new { |created, table| created[table] = [] }
      record = {"pos_bike" => pos_bike.attributes, "pos_ownership" => pos_bike.current_ownership.attributes,
                "pos_send_email" => pos_bike.current_ownership.calculated_send_email.present?,
                "vehicle_specifications" => {"bike" => bike.vehicle_specification&.attributes,
                                             "pos_bike" => pos_bike.vehicle_specification&.attributes}}
      MOVED_MODELS.each { move(it.unscoped.where(bike_id: bike.id), bike_id: pos_bike.id) }
      move(GraduatedNotification.unscoped.where(primary_bike_id: bike.id), primary_bike_id: pos_bike.id)
      # What they submitted, which a pending education course acknowledgment links to
      move(BParam.where(created_bike_id: bike.id), created_bike_id: pos_bike.id)
      move(ImpoundClaim.where(bike_submitting_id: bike.id), bike_submitting_id: pos_bike.id)
      # Recalculating alerts only visits live bikes. AfterBikeSaveJob refreshes the owner's alert slugs
      move(UserAlert.active.where(bike_id: bike.id), resolved_at: Time.current, updated_at: Time.current)
      move(PublicImage.unscoped.where(imageable: bike), imageable_id: pos_bike.id)
      move(Sale.where(item: bike), item_id: pos_bike.id)
      merge_vehicle_specification(bike, pos_bike)
      # Gear is its Strava athlete's
      unless StravaGear.where(item: pos_bike).exists?
        move(StravaGear.where(item: bike, strava_integration: StravaIntegration.where(user_id: bike.user_id)), item_id: pos_bike.id)
      end
      # Moved rather than claimed, which would make the owner its claimer and add organizations. The update has
      # no user, so it doesn't count toward anyone's unorganized claims
      sticker_ids = move(bike.bike_stickers, bike_id: pos_bike.id, previous_bike_id: bike.id, updated_at: Time.current)
      BikeSticker.where(id: sticker_ids).each do |bike_sticker|
        @created["bike_sticker_updates"] << BikeStickerUpdate.create!(bike_sticker:, bike: pos_bike).id
      end
      merge_bike_organizations(bike, pos_bike)
      # One note per organization
      move(bike.bike_organization_notes.where.not(organization_id: pos_bike.bike_organization_notes.select(:organization_id)),
        bike_id: pos_bike.id)
      merge_attributes(bike, pos_bike, different_email)
      pos_bike.save!
      bike.destroy!
      record.merge("changes" => @changes, "created" => @created)
    end

    def move(relation, **updates)
      columns = updates.keys - [:updated_at]
      # Locked, so before can't go stale ahead of the update
      rows = relation.lock.pluck(:id, *columns)
      return [] if rows.none?

      ids = rows.map(&:first)
      relation.klass.unscoped.where(id: ids).update_all(updates)
      rows.each { |id, *values| record_change(relation.klass.table_name, id, columns.zip(values).to_h, updates) }
      ids
    end

    # An undo checks after is still there. Times aren't compared
    def record_change(table, id, before, after)
      @changes << {"table" => table, "id" => id, "before" => before.stringify_keys,
                   "after" => after.reject { |_column, value| value.is_a?(Time) }.stringify_keys}
    end

    # Graduated (deleted) memberships come too, since a graduated notification's renewal link restores its membership
    def merge_bike_organizations(bike, pos_bike)
      bike_organizations = BikeOrganization.unscoped.where(bike_id: [bike.id, pos_bike.id]).to_a
      merged_organization_ids = bike_organizations.filter_map { it.organization_id if it.bike_id == bike.id }
      # A current membership over a graduated one
      pos_bike_organizations = bike_organizations.select { it.bike_id == pos_bike.id }.sort_by { it.deleted? ? 0 : 1 }
        .index_by(&:organization_id)
      bike_organizations.select { it.bike_id == bike.id }.each do |bike_organization|
        pos_bike_organization = pos_bike_organizations[bike_organization.organization_id]
        if pos_bike_organization.blank? || (pos_bike_organization.deleted? && !bike_organization.deleted?)
          record_change("bike_organizations", bike_organization.id, {bike_id: bike.id}, {bike_id: pos_bike.id})
          bike_organization.update_columns(bike_id: pos_bike.id)
        else
          # The moved graduated notifications graduate the kept bike from the organization
          move(GraduatedNotification.unscoped.where(bike_organization_id: bike_organization.id),
            bike_organization_id: pos_bike_organization.id)
        end
      end
      # For organizations the owner's registration was in, the most restrictive edit permission any membership of
      # either bike had, current or graduated. Other organizations' memberships are the POS registration's own
      restricted_organization_ids = bike_organizations.select(&:can_not_edit_claimed).map(&:organization_id) &
        merged_organization_ids
      move(BikeOrganization.unscoped.where(bike_id: pos_bike.id, organization_id: restricted_organization_ids, can_not_edit_claimed: false),
        can_not_edit_claimed: true, updated_at: Time.current)
    end

    # The owner's values win where they have one, as their frame_model does
    def merge_vehicle_specification(bike, pos_bike)
      specification = bike.vehicle_specification
      return if specification.blank?

      pos_specification = pos_bike.vehicle_specification || pos_bike.build_vehicle_specification
      pos_specification.update!(specification.slice(:bikebook_model_id, :bikebook_market).compact)
      @created["vehicle_specifications"] << pos_specification.id if pos_specification.previously_new_record?
      specification.destroy!
    end

    # Another email's name, phone and location stay that person's
    def merge_attributes(bike, pos_bike, different_email)
      if different_email
        # Detached, or editing the bike would bring it back. The owner's location is set on save
        move(AddressRecord.where(kind: :bike, bike_id: pos_bike.id), bike_id: nil, updated_at: Time.current)
        pos_bike.assign_attributes(address_record_id: nil, address_set_manually: false, latitude: nil, longitude: nil)
      end
      if bike.address_set_manually && bike.address_record.present?
        record_change("address_records", bike.address_record_id, {bike_id: bike.address_record.bike_id}, {bike_id: pos_bike.id})
        bike.address_record.update!(bike_id: pos_bike.id)
        pos_bike.assign_attributes(address_record_id: bike.address_record_id, address_set_manually: true)
      end

      # The owner's registration address and info go to the ownership, with their email, or an account confirmed with
      # the shop's email would claim it
      owner_ownership = bike.current_ownership
      pos_ownership = pos_bike.current_ownership
      if owner_ownership&.address_record.present? && owner_ownership.address_record.bike_id != pos_bike.id
        record_change("address_records", owner_ownership.address_record_id, {bike_id: owner_ownership.address_record.bike_id},
          {bike_id: pos_bike.id})
        owner_ownership.address_record.update!(bike_id: pos_bike.id)
      end
      # The shop's details, when they're the owner's
      shop_ownership = pos_ownership unless different_email
      pos_ownership.update!(claimed: true, token: nil, user_id: bike.user_id, owner_email: bike.user&.email || pos_ownership.owner_email,
        owner_name: owner_ownership&.owner_name.presence || shop_ownership&.owner_name,
        registration_info: shop_ownership&.registration_info.to_h.merge(owner_ownership&.registration_info.to_h.compact_blank),
        address_record_id: owner_ownership&.address_record_id || shop_ownership&.address_record_id)
      # Saving the ownership can create its address from the registration info
      @created["address_records"] << pos_ownership.address_record_id if pos_ownership.address_record&.previously_new_record?

      pos_bike.assign_attributes(bike.slice(*OWNER_ATTRIBUTES))
      pos_bike.assign_attributes(bike.user_hidden ? {marked_user_hidden: true} : {marked_user_unhidden: true})
    end
  end
end
