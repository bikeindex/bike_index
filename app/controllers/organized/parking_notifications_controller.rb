module Organized
  class ParkingNotificationsController < Organized::BaseController
    include Binxtils::SortableTable

    DEFAULT_PER_PAGE = 200
    before_action :ensure_access_to_parking_notifications!, only: %i[index new create]
    around_action :set_reading_role, only: :index
    # A component takes its content type from the request
    before_action :force_html_response, only: :new

    before_action :set_failed_and_repeated_ivars

    def index
      @search_bounding_box = search_bounding_box
      @per_page = permitted_per_page(default: DEFAULT_PER_PAGE, max: ParkingNotification::MAX_PER_PAGE)

      @interpreted_params = BikeSearchable.searchable_interpreted_params(permitted_org_registration_search_params, ip: forwarded_ip_address)
      @selected_query_items_options = BikeSearchable.selected_query_items_options(@interpreted_params)

      @search_kind = if ParkingNotification.kinds.include?(params[:search_kind]).present?
        params[:search_kind]
      else
        "all"
      end
      # If we're searching impound_notifications, you can't search current or replaced
      @unpermitted_statuses = (@search_kind == "impound_notification") ? %w[current replaced] : []
      permitted_statuses = ParkingNotification.statuses + %w[all resolved]
      @search_status = permitted_statuses.include?(params[:search_status]) ? params[:search_status] : "current"
      @search_status = "all" if @unpermitted_statuses.include?(@search_status)

      @search_unregistered = %w[only_unregistered not_unregistered].include?(params[:search_unregistered]) ? params[:search_unregistered] : "all"

      respond_to do |format|
        format.html { render index_component }
      end
    end

    def new
      kind = params[:kind].presence_in(ParkingNotification.kinds)
      if old_unregistered_notification_view?
        return redirect_to(new_organization_bike_path(organization_id: current_organization.to_param, parking_notification: true, kind:))
      end

      render Pages::Org::ParkingNotifications::New::Component.new(organization: current_organization, current_user:, kind:)
    end

    def show
      @parking_notification = parking_notifications.find(params[:id])
      @bike = @parking_notification.bike
      # The bike's own page title (SharedBlocks::HeaderTags), "Abandoned Trek"
      @bike_title = [(@bike.status_humanized.titleize unless @bike.status_with_owner?), @bike.title_string].compact.join(" ")
      @page_title = "#{@bike_title} Parking Notification"
    end

    def create
      if params[:kind].present? # It's a send_additional kind
        create_and_send_repeats(params[:kind], params[:ids].as_json)
      else
        @parking_notification = ParkingNotification.new(permitted_parameters)
        @parking_notification.skip_update = @parking_notification.impound_notification?
        if !@parking_notification.save
          flash[:error] = translation(:unable_to_create, errors: @parking_notification.errors.full_messages.to_sentence)
        elsif @parking_notification.impound_notification?
          impound_before_redirect
          flash[:success] = translation(:successfully_impounded, bike_type: @parking_notification.bike.type)
        else
          flash[:success] = translation(:successfully_created, bike_type: @parking_notification.bike.type)
        end
      end
      if @redirect_location.present?
        redirect_to @redirect_location
      else
        redirect_back(fallback_location: organization_parking_notifications_path(organization_id: current_organization.to_param))
      end
    end

    private

    def sortable_columns
      %w[created_at updated_at user_id kind repeat_number]
    end

    def parking_notifications
      current_organization.parking_notifications
    end

    def matching_parking_notifications
      return @matching_parking_notifications if defined?(@matching_parking_notifications)

      notifications = parking_notifications
      if params[:search_bike_id].present?
        notifications = notifications.where(bike_id: params[:search_bike_id])
      end
      unless @search_status == "all"
        notifications = if @search_status == "resolved"
          # Don't include replaced notifications here, they don't matter
          notifications.resolved.not_replaced
        else
          notifications.where(status: @search_status)
        end
      end
      if params[:search_bike_id].present?
        notifications = notifications.where(bike_id: params[:search_bike_id])
      end
      if bike_search_params_present?
        bikes = notifications.bikes.search(@interpreted_params)
        bikes = BikeServices::OrganizedSearch.email_and_name(bikes, params[:search_email])
        notifications = notifications.where(bike_id: bikes.pluck(:id))
      end
      notifications = notifications.notes_matching(params[:search_notes]) if params[:search_notes].present?
      if @search_bounding_box.present?
        notifications = notifications.search_bounding_box(*@search_bounding_box)
      end
      if params[:user_id].present?
        notifications = notifications.where(user_id: user_subject&.id || params[:user_id])
      end
      notifications = notifications.where(kind: @search_kind) unless @search_kind == "all"
      if @search_unregistered == "only_unregistered"
        notifications = notifications.unregistered_bike
      elsif @search_unregistered == "not_unregistered"
        notifications = notifications.not_unregistered_bike
      end
      @matching_parking_notifications = notifications.where(created_at: @time_range)
    end

    def index_component
      parking_notifications = ParkingNotification.preload_bikes(
        matching_parking_notifications.reorder(sortable_order(ParkingNotification))
          .includes(:user).limit(@per_page).load
      )
      Pages::Org::ParkingNotifications::Index::Component.new(
        organization: current_organization,
        current_user:,
        parking_notifications:,
        total_count: (parking_notifications.size < @per_page) ? parking_notifications.size : matching_parking_notifications.count,
        per_page: @per_page,
        # Symbol keys, or organization_id repeats as a query param beside the path segment
        sort_state: sort_state.with(search_params: sort_state.search_params.to_h.symbolize_keys),
        interpreted_params: @interpreted_params.merge(search_email: params[:search_email], search_notes: params[:search_notes]).compact,
        search_kind: @search_kind,
        search_status: @search_status,
        search_unregistered: @search_unregistered,
        unpermitted_statuses: @unpermitted_statuses,
        period: @period,
        start_time: @start_time,
        end_time: @end_time,
        search_bounding_box: @search_bounding_box,
        map_place: (GeocodeHelper.coordinates_for(params[:map_location]).values.compact if params[:map_location].present?),
        map_location: params[:map_location],
        search_bike_id: params[:search_bike_id],
        filtered_user_id: params[:user_id],
        filtered_user: (user_subject || User.find_by_id(params[:user_id]) if params[:user_id].present?),
        notifications_failed_resolved: @notifications_failed_resolved,
        repeated_kind: @repeated_kind
      )
    end

    # Otherwise the redirect beats the job, and the page still offers the form that just
    # impounded the bike. The email stays in sidekiq, where a failed delivery retries
    def impound_before_redirect
      ProcessParkingNotificationJob.new.perform(@parking_notification.id, true)
    ensure
      ProcessParkingNotificationJob.perform_async(@parking_notification.id)
    end

    def permitted_parameters
      use_entered_address = Binxtils::InputNormalizer.boolean(params.dig(:parking_notification, :use_entered_address))
      params.require(:parking_notification)
        .permit(:message, :internal_notes, :bike_id, :kind, :is_repeat, :image, :image_cache,
          :latitude, :longitude, :accuracy, :street, :city, :postal_code, :region_record_id, :region_string, :country_id)
        .merge(user_id: current_user.id, organization_id: current_organization.id,
          use_entered_address: use_entered_address)
    end

    def create_and_send_repeats(kind, ids)
      ids_array = ids if ids.is_a?(Array)
      ids_array = ids.keys if ids.is_a?(Hash) # parameters submitted look like this ids: { "12" => "12" }
      ids_array ||= ids.to_s.split(",")
      ids_array = ids_array.map { |id| id.strip.to_i }.reject(&:blank?)
      if ids_array.empty?
        flash[:error] = "No notifications selected!"
        return true
      end

      selected_notifications = parking_notifications.where(id: ids_array)
      # We can't update already resolved notifications - so add them to an ivar for displaying
      notifications_failed_resolved_ids = selected_notifications.resolved.pluck(:id)
      success_ids = []
      ids_repeated = []

      selected_notifications.active.each do |parking_notification|
        target_notification = parking_notification.current_associated_notification
        # Don't repeat notifications already sent, or previous to ones already targeted
        next if (ids_repeated + success_ids).include?(target_notification.id)

        ids_repeated << target_notification.id
        new_notification = target_notification.retrieve_or_repeat_notification!(kind: kind, user_id: current_user.id)
        success_ids << new_notification.id
      end
      @notifications_repeated = ParkingNotification.where(id: ids_repeated)
      # If sending only one repeat notification, redirect to that notification
      if ids_array.count == 1 && success_ids.count == 1
        @redirect_location = organization_parking_notification_path(success_ids.first, organization_id: current_organization.to_param)
      end
      session[:notifications_repeated_ids] = @notifications_repeated.pluck(:id)
      # If the notification was repeated, it can't also be failed (relevant when marking resolved)
      session[:notifications_failed_resolved_ids] = notifications_failed_resolved_ids - session[:notifications_repeated_ids]
      @notifications_failed_resolved ||= ParkingNotification.where(id: session[:notifications_failed_resolved_ids])
      session[:repeated_kind] = kind
      # I don't think there will be a failure without error, retrieve_or_repeat_notification! should throw an error
      # rescuing makes it difficult to diagnose the problem, so we're just going to silently fail. sry
      # flash[:error] = "Unable to send notifications for #{(ids - success_ids).map { |i| "##{i}" }.join(", ")}"
    end

    def set_failed_and_repeated_ivars
      return true unless session[:repeated_kind].present?

      @repeated_kind = session.delete(:repeated_kind)
      notifications_failed_resolved_ids = session.delete(:notifications_failed_resolved_ids)
      notifications_repeated_ids = session.delete(:notifications_repeated_ids)
      if notifications_failed_resolved_ids.present?
        @notifications_failed_resolved = parking_notifications.where(id: notifications_failed_resolved_ids)
          .includes(:user, :bike, :impound_record)
      end
      if notifications_repeated_ids.present?
        @notifications_repeated = parking_notifications.where(id: notifications_repeated_ids)
          .includes(:user, :bike, :impound_record)
      end
    end

    def ensure_access_to_parking_notifications!
      return true if current_organization.enabled?("parking_notifications") || current_user.superuser?
      return true if creating_impound_notification? && current_organization.enabled?("impound_bikes")

      raise_do_not_have_access!
    end

    # On create, params[:kind] sends repeats of existing notifications, which is the parking feature
    def creating_impound_notification?
      case action_name
      when "new" then params[:kind] == "impound_notification"
      when "create" then params[:kind].blank? && params.dig(:parking_notification, :kind) == "impound_notification"
      end
    end

    def bike_search_params_present?
      @interpreted_params.except(:stolenness).values.any? || @selected_query_items_options.any? || params[:search_email].present?
    end

    def search_organization_bikes
      bikes = current_organization.parking_notification_bikes
      bikes = bikes.search(@interpreted_params)
      bikes = bikes.organized_email_search(params[:email]) if params[:email].present?
      bikes
    end

    def search_bounding_box
      return nil unless params[:search_southwest_coords].present? && params[:search_northeast_coords].present?

      [params[:search_southwest_coords].split(","), params[:search_northeast_coords].split(",")].flatten.map(&:to_f)
    end
  end
end
