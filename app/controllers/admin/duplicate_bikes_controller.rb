module Admin
  class DuplicateBikesController < Admin::BaseController
    include Binxtils::SortableTable
    include Admin::TokenAccessible

    token_accessible :index, :show

    LINK_PARAM_KEYS = %w[sort direction page per_page reference_bike_id bike_ids].freeze
    # A review loads every record in the group. A segment shared by thousands of bikes ("000000") is
    # sent back to the list rather than loaded; the largest whole-serial group is a few hundred
    MAX_REVIEW_RECORDS = 500

    around_action :set_reading_role, only: %i[index show]
    helper_method :link_params

    def index
      return dashboard unless params[:search_view] == "segments"

      @per_page = permitted_per_page(default: 25)
      groups = matching_groups.order(added_bike_at: :desc, id: :desc)
      @pagy, @duplicate_groups = pagy(:countish, groups, limit: @per_page, page: permitted_page)
      group_ids = @duplicate_groups.map(&:id)
      @segments = NormalizedSerialSegment.where(duplicate_bike_group_id: group_ids).group(:duplicate_bike_group_id).minimum(:segment)
      @group_statistics = group_statistics(group_ids)
    end

    def show
      if params[:id] == "serial"
        reference = Bike.unscoped.find(params[:reference_bike_id])
        return head :bad_request if reference.manufacturer_id.nil? || reference.serial_normalized_no_space.to_s.length < 6

        bikes = BikeDuplicatesServices::Finder.serial_bikes(reference)
      elsif params[:id] == "compare"
        values = Array(params[:bike_ids]).flat_map { it.to_s.split(",") }.map(&:strip).compact_blank.uniq
        invalid = values.grep_v(/\A\d+\z/)
        compare_params = {search_view: "segments", bike_ids: values.join(",")}
        return review_error("Not bike record IDs: #{invalid.join(", ")}", **compare_params) if invalid.any?
        return review_error("Enter between 2 and 50 bike record IDs to compare", **compare_params) unless values.size.between?(2, 50)

        bikes = Bike.unscoped.where(id: values.map(&:to_i))
        missing = values.map(&:to_i) - bikes.pluck(:id)
        return review_error("No bike records with IDs: #{missing.join(", ")}", **compare_params) if missing.any?
      else
        @duplicate_group = DuplicateBikeGroup.find(params[:id])
        # Admins review every record in the group, including hidden and deleted ones
        bikes = @duplicate_group.bikes.unscope(where: %i[example user_hidden deleted_at likely_spam])
      end

      records_count = bikes.count
      if records_count > MAX_REVIEW_RECORDS
        return review_error("#{records_count} records are too many to review together", search_view: @duplicate_group && "segments")
      end

      # Summaries cover every record, so the whole group loads
      all_bikes = bikes.default_includes.includes(:manufacturer, :creation_organization,
        :bike_organizations, :bike_stickers, ownerships: :organization).reorder(:created_at, :id).to_a
      raise ActiveRecord::RecordNotFound if all_bikes.empty?
      @bikes_count = all_bikes.size
      @reference_bike = if params[:reference_bike_id].blank?
        all_bikes.min_by(&:id)
      else
        all_bikes.find { it.id == params[:reference_bike_id].to_i } ||
          # A snapshot's reference can be deleted, or marked example or spam, after it's listed. The serial's
          # live records still compare, from the oldest
          ((params[:id] == "serial") ? all_bikes.first : raise(ActiveRecord::RecordNotFound))
      end
      @review = BikeDuplicatesServices::Review.new(bikes: all_bikes, reference_bike: @reference_bike)
      # Not for an arbitrary comparison, which can leave out the shop registration a match would pick
      if params[:id] != "compare" && all_bikes.any? { @review.pos?(it) }
        @pos_registration_matches = PosRegistrationMatch.involving_bike_ids(all_bikes.map(&:id)).admin_table_includes
        @pos_match_bike_ids = all_bikes.reject { @review.pos?(it) }.map(&:id)
      end
      @contact_group = @review.contact_groups.find { it.number == params[:search_contact].to_i }
      @per_page = permitted_per_page(default: 25)
      listed_bikes = @contact_group&.bikes || all_bikes
      listed_bikes = listed_bikes.reverse if sort_direction == "desc"
      @pagy, @bikes = pagy(:offset, listed_bikes, limit: @per_page, page: permitted_page)

      respond_to do |format|
        format.html
        format.json { render json: review_json }
      end
    end

    private

    # Tooling reads the JSON - a token in an HTML page's URL would sit in browser history and copied links
    def require_index_admin!
      return head(:not_acceptable) if token_request? && !request.format.json?

      super
    end

    def review_error(message, **redirect_params)
      respond_to do |format|
        format.html do
          flash[:error] = message
          redirect_to admin_duplicate_bikes_path(redirect_params)
        end
        format.json { render json: {error: message}, status: :unprocessable_content }
      end
    end

    # url_for reads host, protocol and the like from its hash, so links only carry the page's own params
    def link_params
      request.query_parameters.select { |key, _| key.start_with?("search_") || LINK_PARAM_KEYS.include?(key) }
    end

    def dashboard
      @per_page = permitted_per_page(default: 25)
      @kind = params[:search_kind].presence_in(BikeDuplicatesServices::Finder::KINDS.keys) || "handoff_priority"
      @group_snapshot = BikeDuplicatesServices::Finder.fetch_group_snapshot(@kind)
      @group_snapshot_failed_at = BikeDuplicatesServices::Finder.group_snapshot_failed_at
      unless @group_snapshot
        return respond_to do |format|
          format.html { render :preparing }
          format.json { render json: {status: "preparing", failed_at: @group_snapshot_failed_at&.to_i}, status: :accepted }
        end
      end

      groups = @group_snapshot[:groups]
      if params[:search_organization_id].present?
        @organization = Organization.unscoped.find_by(id: Integer(params[:search_organization_id], exception: false))
        groups = groups.select { it["organization_ids"].include?(@organization&.id) }
      end
      if params[:search_bike_id].present?
        bike_id = Integer(params[:search_bike_id], exception: false)
        groups = groups.select { it["bike_ids"].include?(bike_id) }
      end
      @without_match = params[:search_without_match].present?
      if @without_match
        # Groups with a shop registration that no match involves
        groups = groups.select { it["pos_count"].to_i.positive? }
        matched_pairs = PosRegistrationMatch.involving_bike_ids(groups.flat_map { it["bike_ids"] }).pluck(:bike_id, :pos_bike_id)
        groups = groups.reject { |group| matched_pairs.any? { (it - group["bike_ids"]).none? } }
      end
      @queue_groups_count = groups.size
      @cue = params[:search_cue].presence_in(BikeDuplicatesServices::Cues::FILTERS.keys)
      groups, @cue_counts = BikeDuplicatesServices::Cues.filter(groups, @cue)
      # The snapshot is already largest first; other sorts keep the lowest bike ID first on ties
      unless sort_column == default_column && sort_direction == default_direction
        sign = (sort_direction == "desc") ? -1 : 1
        groups = groups.sort_by { [sign * it[sort_column].to_f, it["reference_id"]] }
      end
      @groups_count = groups.size
      @registrations_count = groups.sum { it["record_count"] }
      @pagy, @groups = pagy(:offset, groups, limit: @per_page, page: permitted_page)
      # The snapshot can be hours old, so the listed groups' stolen veto is read live. Only the
      # listed groups get their cues and times built
      stolen_serials = BikeDuplicatesServices::Finder.stolen_serials(@groups.map { it["serial"] })
      pos_registration_matches = @without_match ? [] : PosRegistrationMatch.involving_bike_ids(@groups.flat_map { it["bike_ids"] }).to_a
      @groups = @groups.map do |group|
        group.merge("serial_stolen" => stolen_serials.include?(group["serial"]), "cues" => BikeDuplicatesServices::Cues.group_cues(group),
          "first_at" => Time.zone.at(group["first_at"]), "last_at" => Time.zone.at(group["last_at"]),
          "pos_registration_matches" => pos_registration_matches.select { ([it.bike_id, it.pos_bike_id] - group["bike_ids"]).none? })
      end
      respond_to do |format|
        format.html do
          @representatives = Bike.unscoped.where(id: @groups.map { it["reference_id"] })
            .includes(:manufacturer, :ownerships).index_by(&:id)
          @organizations = Organization.unscoped.where(id: @groups.flat_map { it["organization_ids"] }).index_by(&:id)
          render :dashboard
        end
        format.json { render json: dashboard_json }
      end
    end

    # Token JSON never carries contact emails
    def dashboard_json
      {generated_at: @group_snapshot[:generated_at], kind: @kind, cue: @cue, sort: sort_column, direction: sort_direction,
       queues: BikeDuplicatesServices::Finder::KINDS.to_h { |kind, label| [kind, {label:, **@group_snapshot[:counts].fetch(kind)}] },
       cue_counts: @cue_counts, registrations_count: @registrations_count,
       page: @pagy.page, per_page: @per_page, total_count: @pagy.count, groups: @groups.map { group_json(it) }}
    end

    def group_json(group)
      group.slice("reference_id", "bike_ids", "manufacturer_id", "serial", "record_count", "first_at", "last_at", "kind",
        "serial_stolen", "test_count", "email_count", "account_count", "organization_ids", "handoff_priority", "cues")
    end

    def review_json
      {reference_bike_id: @reference_bike.id, records_count: @bikes_count, serial_stolen: @review.serial_stolen?,
       not_a_serial: @review.not_a_serial, readiness: @review.readiness, checks: @review.readiness_checks, cues: @review.cues,
       shared_fields: @review.shared_fields.to_h { [it, @review.field_value(@reference_bike, it)] },
       differing_fields: @review.differing_fields.to_h { [it, @review.field_distribution(it)] },
       contact_groups: @review.contact_groups, test_bike_ids: @review.bikes.select { @review.test?(it) }.map(&:id), contact_group: @contact_group&.number,
       direction: sort_direction, page: @pagy.page, per_page: @per_page, total_count: @pagy.count,
       records: @bikes.map { record_json(it) }}
    end

    def record_json(bike)
      initial = @review.initial_ownership(bike)
      bike.as_json(only: %w[id created_at manufacturer_id frame_model year serial_number status])
        .merge("serial_normalized" => bike.serial_normalized_no_space, "source" => @review.source(bike),
          "initial_organization_id" => @review.organization(bike)&.id, "initial_account_id" => initial&.user_id,
          "current_account_id" => bike.current_ownership&.user_id, "claim_status" => @review.claim_status(initial),
          "transferred" => @review.transferred?(bike), "contact_group" => @review.contact_group(bike)&.number,
          "differences" => @review.differences(bike), "test" => @review.test?(bike),
          "stolen_record_count" => @review.stolen_count(bike))
    end

    # Comparison records sort by registration; dashboard groups (snapshot hashes) by record count,
    # first or latest registration. The segments view has a fixed order
    def sortable_columns
      (action_name == "show") ? %w[created_at] : %w[record_count first_at last_at]
    end

    # Comparison records read oldest first, like the registration history
    def default_direction = (action_name == "show") ? "asc" : "desc"

    def matching_groups
      groups = case params[:search_ignored]
      when "all" then DuplicateBikeGroup.all
      when "true" then DuplicateBikeGroup.where(ignore: true)
      else DuplicateBikeGroup.unignored
      end
      if params[:search_bike_id].present?
        groups = groups.where(id: NormalizedSerialSegment.where(bike_id: params[:search_bike_id]).select(:duplicate_bike_group_id))
      end
      groups
    end

    def group_statistics(group_ids)
      NormalizedSerialSegment.where(duplicate_bike_group_id: group_ids)
        .joins("INNER JOIN bikes ON bikes.id = normalized_serial_segments.bike_id")
        .group(:duplicate_bike_group_id)
        .pluck(:duplicate_bike_group_id, Arel.sql("COUNT(DISTINCT bikes.id)"),
          Arel.sql("COUNT(DISTINCT NULLIF(bikes.serial_normalized_no_space, ''))"),
          Arel.sql("COUNT(DISTINCT bikes.manufacturer_id)"),
          Arel.sql("COUNT(DISTINCT bikes.id) FILTER (WHERE #{BikeDuplicatesServices::Finder.stolen_history_sql("bikes")})"))
        .to_h { |id, count, serials, manufacturers, stolen| [id, {count:, serials:, manufacturers:, stolen:}] }
    end
  end
end
