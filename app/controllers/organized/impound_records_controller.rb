module Organized
  class ImpoundRecordsController < Organized::BaseController
    include Binxtils::SortableTable

    MIN_DISTANCE = 0.01
    DEFAULT_DISTANCE = 1

    before_action :find_impound_record, except: [:index]

    def index
      @per_page = permitted_per_page
      @render_results = Binxtils::InputNormalizer.boolean(params[:search_no_js]) || turbo_request?
      @interpreted_params = BikeSearchable.searchable_interpreted_params(permitted_org_registration_search_params, ip: forwarded_ip_address)
      @selected_query_items_options = BikeSearchable.selected_query_items_options(@interpreted_params)
      @multi_update_open = Binxtils::InputNormalizer.boolean(params[:multi_update])
      @result_view = Pages::Org::Search::Wrapper::Component.permitted_result_view(params[:search_result_view])
      @search_proximity = GeocodeHelper.permitted_distance(params[:search_proximity],
        min_distance: MIN_DISTANCE, default_distance: DEFAULT_DISTANCE, unit: search_distance_unit)
      @search_status = params[:search_status].presence_in(available_statuses) || available_statuses.first
      @search_unregisteredness = params[:search_unregisteredness]
        .presence_in(ComponentStructs::OrgImpoundSearchSettings::UNREGISTEREDNESS_LABELS.keys) || "all"

      if chart_only?
        render Pages::Org::Search::ChartCard::Component.new(scope: "search", chart: impound_records_chart), layout: false
      elsif @render_results
        @pagy, @impound_records = pagy(:countish, available_impound_records.reorder(sortable_order(ImpoundRecord))
          .includes(:user, :location, :impound_claims, :noted_updates, address_record: :region_record, impounded_from_address_record: :region_record), limit: @per_page, page: permitted_page)
        respond_to do |format|
          format.html
          format.turbo_stream
        end
      end
    end

    def show
      @approved_impound_claim = @impound_record.impound_claims.approved.first
    end

    def update
      return multi_update_response(params[:ids].as_json) if params[:id] == "multi_update"

      @impound_record_update = @impound_record.impound_record_updates.new(permitted_parameters)
      is_valid_kind = @impound_record.update_kinds.include?(@impound_record_update.kind)
      if @impound_record.update_kinds.include?(@impound_record_update.kind) && @impound_record_update.save
        record_user_event(:impound_update, organization: current_organization, bike_id: @impound_record.bike_id)
        flash[:success] = "Recorded #{@impound_record_update.kind_humanized}"
        redirect_to organization_impound_record_path(@impound_record.display_id, organization_id: current_organization.to_param)
      else
        flash[:error] = if is_valid_kind
          @impound_record_update.errors.full_messages.to_sentence
        else
          "Sorry, you can't update this impound record with #{@impound_record_update.kind_humanized}"
        end
        render :show
      end
    end

    helper_method :available_impound_records, :available_statuses

    private

    def impound_records
      current_organization.impound_records
    end

    def sortable_columns = ComponentStructs::OrgSearchSettings::IMPOUND_SORTABLE_COLUMN_CELLS.keys

    def impound_records_chart
      return nil if available_impound_records.blank?

      UI::Chart::Component.new(
        series: UI::Chart::Component.time_range_counts(collection: available_impound_records, time_range: @time_range),
        time_range: @time_range,
        stacked: true,
        height: Pages::Org::Search::ChartCard::Component::CHART_HEIGHT
      )
    end

    def available_statuses
      # current ordered the way we want to display
      return @available_statuses if defined?(@available_statuses)

      available_statuses = %w[current resolved all] + (ImpoundRecord.statuses - ["current"])
      available_statuses -= ["expired"] unless current_organization.fetch_impound_configuration.expiration?
      @available_statuses = available_statuses
    end

    def bike_search_params_present?
      @interpreted_params.except(:stolenness, :distance_unit).values.any? || @selected_query_items_options.any? || params[:search_email].present?
    end

    def available_impound_records
      return @available_impound_records if defined?(@available_impound_records)

      a_impound_records = if ImpoundRecord.statuses.include?(@search_status)
        impound_records.where(status: @search_status)
      else
        impound_records.public_send(@search_status)
      end

      if @search_unregisteredness == "only_registered"
        a_impound_records = a_impound_records.registered_bike
      elsif @search_unregisteredness == "only_unregistered"
        a_impound_records = a_impound_records.unregistered_bike
      end

      if bike_search_params_present?
        bikes = a_impound_records.bikes.search(@interpreted_params)
        bikes = BikeServices::OrganizedSearch.email_and_name(bikes, params[:search_email])
        a_impound_records = a_impound_records.where(bike_id: bikes.pluck(:id))
      elsif params[:search_bike_id].present?
        a_impound_records = a_impound_records.where(bike_id: params[:search_bike_id])
      end

      if params[:search_location].present?
        bounding_box = GeocodeHelper.bounding_box(params[:search_location], @search_proximity, unit: search_distance_unit)
        if bounding_box.present?
          a_impound_records = a_impound_records.within_bounding_box(bounding_box)
        else
          flash.now[:notice] = translation(:we_dont_know_location, location: params[:search_location])
        end
      end

      @available_impound_records = a_impound_records.where(created_at: @time_range)
    end

    def find_impound_record
      return if params[:id] == "multi_update" # Can't find a single impound_record!

      # NOTE: Uses display_id, not normal id, unless id starts with pkey-
      @impound_record = impound_records.friendly_find!(params[:id])
    end

    def permitted_parameters
      params.require(:impound_record_update)
        .permit(:kind, :notes, :location_id, :transfer_email)
        .merge(user_id: current_user.id)
    end

    def multi_update_response(ids)
      # Parse the ids, in the variety of formats they may arrive in (duplicates parking_notifications controller)
      ids_array = ids if ids.is_a?(Array)
      ids_array = ids.keys if ids.is_a?(Hash) # parameters submitted look like this ids: { "12" => "12" }
      ids_array ||= ids.to_s.split(",")
      ids_array = ids_array.map { |id| id.strip.to_i }.reject(&:blank?)

      selected_records = impound_records.where(id: ids_array)
      if selected_records.none?
        flash[:error] = "No impound records selected for update!"
      else
        successful = selected_records.select { |impound_record|
          next unless impound_record.update_multi_kinds.include?(permitted_parameters[:kind])

          impound_record.impound_record_updates.create(permitted_parameters)
        }
        successful.each { record_user_event(:impound_update, organization: current_organization, bike_id: it.bike_id) }
        flash[:success] = "Updated #{successful.count} impound record"
      end
      redirect_back(fallback_location: organization_impound_records_path(organization_id: current_organization.to_param))
    end
  end
end
