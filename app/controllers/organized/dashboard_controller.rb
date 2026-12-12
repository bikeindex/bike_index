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

      render_organization
    end

    private

    def render_organization
      dashboard = Pages::Org::Dashboard::Index::Component
      area = dashboard.area?(current_organization)
      distance = dashboard.permitted_distance(params[:search_distance], current_organization)
      only_organization = !area || Binxtils::InputNormalizer.boolean(params[:search_only_organization])
      compare = params[:search_compare] != "0"
      # A verified brand counts every bike of its manufacturer, whoever registered it
      manufacturer = dashboard.manufacturer?(current_organization)
      bikes = if manufacturer
        Bike.unscoped.current.where(manufacturer_id: current_organization.manufacturer_id)
      elsif only_organization
        OrgServices::DashboardCounts.organization_bikes(current_organization)
      else
        current_organization.nearby_bikes(distance)
      end
      blocks = dashboard.blocks(current_organization)

      render dashboard.new(organization: current_organization, current_user:, period: @period, start_time: @start_time,
        end_time: @end_time, area:, distance:, only_organization:, compare:,
        stats: OrgServices::DashboardCounts.stats(organization: current_organization, bikes:, time_range: @time_range,
          compare: dashboard.comparing?(compare, @period), blocks:),
        details: OrgServices::DashboardCounts.details(organization: current_organization, bikes:, time_range: @time_range,
          blocks:, area: manufacturer || !only_organization),
        months: OrgServices::DashboardCounts.months(bikes:, end_time: @time_range.last))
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
