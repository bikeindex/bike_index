module Admin
  class UserEventsController < Admin::BaseController
    include Binxtils::SortableTable

    def index
      @per_page = permitted_per_page(default: 50)
      @pagy, @user_events =
        pagy(:countish, matching_user_events.reorder(sortable_order(UserEvent))
          .includes(:organization, :user, :bike), limit: @per_page, page: permitted_page)
    end

    helper_method :matching_user_events

    private

    def sortable_columns
      %w[created_at kind organization_id user_id bike_id]
    end

    def earliest_period_date
      Time.at(1795996800) # 2026-11-30 - user events added
    end

    def matching_user_events
      user_events = UserEvent.all

      @kind = params[:search_kind].presence_in(UserEvent.kinds.keys) || "all"
      user_events = user_events.where(kind: @kind) unless @kind == "all"

      @organization_kind = params[:search_organization_kind].presence_in(Organization.kinds + ["not_bike_shop"]) || "all"
      # Organizations are in the primary database, so no join; memoized because the chart calls this per kind
      unless @organization_kind == "all"
        @organization_ids ||= if @organization_kind == "not_bike_shop"
          Organization.unscoped.where.not(kind: "bike_shop").pluck(:id)
        else
          Organization.unscoped.where(kind: @organization_kind).pluck(:id)
        end
        user_events = user_events.where(organization_id: @organization_ids)
      end

      user_events = user_events.where(user_id: user_subject&.id || params[:user_id]) if params[:user_id].present?
      user_events = user_events.where(organization_id: current_organization.id) if current_organization.present?
      user_events = user_events.where(bike_id: params[:search_bike_id]) if params[:search_bike_id].present?

      user_events.where(created_at: @time_range)
    end
  end
end
