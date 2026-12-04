module Organized
  class DashboardController < Organized::BaseController
    before_action :set_fallback_period
    before_action :set_period, only: [:index]
    before_action :force_html_response, only: [:index]

    skip_before_action :ensure_not_ambassador_organization!, only: [:root]

    def root
      if current_organization.ambassador?
        redirect_to organization_ambassador_dashboard_path
      else
        redirect_to organization_registrations_path
      end
    end

    def index
      # Only render this page if the organization has overview_dashboard (or it's a superuser)
      if !current_organization.overview_dashboard? && !current_user.superuser?
        redirect_to organization_registrations_path
        return
      end

      if current_organization.official_manufacturer?
        render_manufacturer
      else
        render_organization
      end
    end

    private

    def render_manufacturer
      manufacturer_id = current_organization.manufacturer_id
      @child_organizations = current_organization.organization_view_counts
      @manufacturer_bikes = Bike.unscoped.where(manufacturer_id: manufacturer_id).where(created_at: @time_range)
      stolen_records = StolenRecord.unscoped.left_joins(:bike).where(bikes: {manufacturer_id: manufacturer_id})
        .where(date_stolen: @time_range)
      @stolen_records = stolen_records.where(current: true)
      @recovered_records = stolen_records.where(current: false)
      set_claimed_ownerships
      render "manufacturer"
    end

    def render_organization
      dashboard = Pages::Org::Dashboard::Index::Component
      area = dashboard.area?(current_organization)
      distance = dashboard.permitted_distance(params[:search_distance], current_organization)
      only_organization = !area || Binxtils::InputNormalizer.boolean(params[:search_only_organization])
      # On unless the form says otherwise, and there's no year before all time
      compare = params[:search_compare] != "0" && @period != "all"
      bikes = only_organization ? organization_bikes : area_bikes(distance)
      blocks = dashboard.blocks(current_organization)

      render dashboard.new(organization: current_organization, current_user:, period: @period, start_time: @start_time,
        end_time: @end_time, area:, distance:, only_organization:, compare:,
        stats: OrgServices::DashboardCounts.stats(organization: current_organization, bikes:, time_range: @time_range,
          compare:, blocks:),
        details: OrgServices::DashboardCounts.details(organization: current_organization, bikes:, time_range: @time_range,
          blocks:, area: !only_organization),
        months: OrgServices::DashboardCounts.months(bikes:, end_time: @time_range.last))
    end

    def organization_bikes
      Bike.unscoped.current.where(id: current_organization.bike_organizations.select(:bike_id))
    end

    def area_bikes(distance)
      Bike.unscoped.current.within_bounding_box(GeocodeHelper.bounding_box(current_organization.search_coordinates, distance))
    end

    def set_claimed_ownerships
      return unless current_organization.enabled?("claimed_ownerships")

      non_org_ownerships = Ownership.unscoped.joins(:bike).where(bikes: {creation_organization_id: current_organization.id})
        .where.not(owner_email: current_organization.users.pluck(:email))
      # In general, we're not using Bike#creation_organization_id - mostly, it should be accessed through ownerships
      # but this requires creation_organization_id for ease of joining
      @claimed_ownerships = non_org_ownerships.where(claimed_at: @time_range)
      # We added this - but it isn't a relevant metric for most organizations.
      # It's only relevant to organizations that register to themselves first (e.g. Pro's Closet)
      @ownerships_to_new_owner = non_org_ownerships.where(created_at: @time_range)
    end

    def set_fallback_period
      @period = "year" unless params[:period].present?
    end

    def earliest_period_date
      if current_organization.official_manufacturer?
        Time.parse("2017-01-01")
      else
        earliest_organization_period_date
      end
    end
  end
end
