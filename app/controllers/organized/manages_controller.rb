module Organized
  class ManagesController < Organized::AdminController
    before_action :assign_organization, except: [:landing]
    before_action :force_html_response, only: %i[show locations]

    def show
      @organization.ensure_auto_user
      @page_title = "#{@organization.short_name} settings"
      render_settings
    end

    def locations
      render_locations
    end

    def update
      if @organization.update(permitted_parameters)
        flash[:success] = translation(:updated_successfully, org_name: current_organization.name)
        redirect_back(fallback_location: current_root_path)
      elsif params[:locations_page].present?
        render_locations
      else
        render_settings
      end
    end

    def destroy
      organization_name = current_organization.name
      if current_organization.is_invoiced?
        flash[:notice] = translation(:contact_support_to_delete, org_name: organization_name)
        redirect_to(current_root_path) && return
      end
      notify_admins("organization_destroyed")
      current_organization.destroy
      flash[:notice] = translation(:deleted_org, org_name: organization_name)
      redirect_to user_root_url
    end

    def landing
      render "/landing_pages/show"
    end

    private

    def render_settings
      build_initial_location if @organization.locations.empty?
      render Pages::Org::ProfileSettings::Component.new(organization: @organization, current_user:)
    end

    def render_locations
      build_initial_location if @organization.locations.empty?
      render Pages::Org::ManageLocations::Component.new(organization: @organization, current_user:, current_country_id:)
    end

    def build_initial_location
      location = @organization.locations.build(name: @organization.name)
      location.address_record = location.find_or_build_address_record(current_country_id:)
    end

    def assign_organization
      @organization = current_organization
    end

    def current_root_path
      organization_manage_path(organization_id: current_organization.to_param)
    end

    def permitted_parameters
      params.require(:organization).permit(:name, :website, :embedable_user_email, :short_name,
        :avatar, :lightspeed_register_with_phone, :direct_unclaimed_notifications, :send_self_registration_email,
        permitted_kind, show_on_map_if_permitted, locations_attributes:)
    end

    def permitted_kind
      return "ambassador" if @organization.ambassador?

      new_kind = params.dig(:organization, :kind)
      Organization.user_creatable_kinds.include?(new_kind) ? new_kind : @organization.kind
    end

    def show_on_map_if_permitted
      current_organization.lock_show_on_map ? [] : [:show_on_map]
    end

    def locations_attributes
      %i[name phone email id _destroy publicly_visible impound_location default_impound_location] +
        [address_record_attributes: AddressRecord.permitted_params + [:id]]
    end

    def notify_admins(type)
      AdminNotifier.new.for_organization(organization: current_organization, user: current_user, type: type)
    end
  end
end
