module Organized
  class BaseController < ApplicationController
    before_action :ensure_not_ambassador_organization! # , except: :root
    before_action :ensure_current_organization!
    before_action :ensure_member!

    def ensure_member!
      ensure_member_of!(current_organization)
    end

    def ensure_admin!
      return true if current_user&.admin_of?(current_organization)
      return false unless ensure_member! # if this fails, we're already redirecting

      flash[:error] = translation(:must_be_org_admin,
        scope: [:controllers, :organized, :base, __method__])
      redirect_to(organization_root_path) && return
    end

    def ensure_ambassador_authorized!
      if current_organization&.ambassador?
        return true if current_user&.superuser? || current_user&.ambassador?

        flash[:error] = translation(:must_be_ambassador,
          scope: [:controllers, :organized, :base, __method__])
      else
        flash[:error] = translation(:must_be_in_ambassador_org,
          scope: [:controllers, :organized, :base, __method__])
      end
      redirect_to user_root_url
    end

    def ensure_not_ambassador_organization!
      return true unless current_organization&.ambassador?

      flash[:error] = translation(:must_be_an_admin,
        scope: [:controllers, :organized, :base, __method__])
      redirect_to(organization_root_path) && return
    end

    # The page header marks a page a superuser reaches past the organization's features
    def feature_enabled_or_superuser?(enabled)
      return true if enabled

      @superuser_feature_override = current_user&.superuser?
    end

    def raise_do_not_have_access!
      flash[:error] = translation(:raise_do_not_have_access, scope: [:controllers, :organized, :base])
      redirect_to(organization_root_path) && return
    end

    # The chart card's frame asking, with no param: its scope links put the URL in the
    # address bar, where a reload has to be the whole page
    def chart_only?
      turbo_frame_request_id == Pages::Org::Search::ChartCard::Component::FRAME_ID.to_s
    end
  end
end
