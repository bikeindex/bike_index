module Organized
  class ExportsController < Organized::BaseController
    before_action :ensure_access_to_exports!
    before_action :find_export, except: %i[index new create]
    before_action :force_html_response, only: %i[new create]

    def index
      @per_page = permitted_per_page
      @pagy, @exports = pagy(:countish, exports.order(created_at: :desc), limit: @per_page, page: permitted_page)
    end

    def show
      @avery_export_redirect = params[:avery_redirect].present?
      redirect_to(@export.avery_export_url, allow_other_host: true) if @avery_export_redirect && @export.avery_export_url.present?
    end

    def new
      @export ||= Export.new(permitted_new_parameters)
      render_new
    end

    def create
      if Binxtils::InputNormalizer.boolean(params.dig(:export, :avery_export))
        error = create_avery_export
      else
        @export = Export.new(permitted_parameters)
        @export.options[:impounded_bikes] = Binxtils::InputNormalizer.boolean(params[:include_impounded_bikes])
        @export.options[:partial_registrations] = !@export.options[:impounded_bikes] && partial_registration_params
      end
      if error.blank? && @export.update(kind: "organization", organization_id: current_organization.id, user_id: current_user.id)
        OrganizationExportJob.perform_async(@export.id)
        if @export.avery_export? # Send to the show page, with avery export parameter set so we can redirect when the processing is finished
          flash[:success] = translation(:with_avery_redirect)
          redirect_to organization_export_path(organization_id: current_organization.to_param, id: @export.id, avery_redirect: true)
        else
          flash[:success] = translation(:wait_to_download)
          redirect_to organization_exports_path(organization_id: current_organization.to_param)
        end
      else
        flash.now[:error] = error if error
        render_new
      end
    end

    def update
      if params[:undo_bike_stickers] && @export.assign_bike_codes?
        @export.undo_bike_stickers_and_record!
        flash[:success] = translation(:bike_stickers_undone)
      else
        flash[:error] = translation(:unknown_update_action)
      end
      redirect_to organization_export_path(organization_id: current_organization.to_param, id: @export.id)
    end

    def destroy
      @export.remove_bike_stickers(current_user)
      @export.destroy
      flash[:success] = translation(:export_deleted)
      redirect_to organization_exports_path(organization_id: current_organization.to_param)
    end

    private

    def render_new
      render Pages::Org::NewExport::Component.new(organization: current_organization, export: @export)
    end

    # Returns the error blocking it, if there is one
    def create_avery_export
      @export = Export.new(avery_export_parameters) # Note: avery export can't include partials
      return translation(:do_not_have_permission) unless current_organization.enabled?("avery_export")

      bike_sticker = current_organization.bike_stickers.lookup(@export.bike_code_start) if @export.bike_code_start.present?
      translation(:sticker_already_assigned) if bike_sticker&.claimed?
    end

    def permitted_new_parameters
      # For new, params aren't in export (to save encoding space)
      params.permit(*params_with_assigned_codes)
    end

    def permitted_parameters
      params.require(:export).permit(*params_with_assigned_codes)
    end

    def params_with_assigned_codes
      attrs = %i[timezone start_at end_at file_format custom_bike_ids only_custom_bike_ids]
      attrs += [:bike_code_start] if Binxtils::InputNormalizer.boolean(params.dig(:export, :assign_bike_codes))
      attrs + [headers: []]
    end

    def avery_export_parameters
      params.require(:export).permit(:timezone, :start_at, :end_at, :bike_code_start,
        :custom_bike_ids, :only_custom_bike_ids)
        .merge(avery_export: true)
    end

    def find_export
      scope = current_user.superuser? ? Export.unscoped.where(organization_id: current_organization.id) : exports
      @export = scope.find(params[:id])
    end

    def exports
      Export.where(organization_id: current_organization.id, kind: "organization")
    end

    def partial_registration_params
      return false unless current_organization.enabled?("show_partial_registrations")

      include_full = Binxtils::InputNormalizer.boolean(params[:include_full_registrations])
      include_partial = Binxtils::InputNormalizer.boolean(params[:include_partial_registrations])
      return false unless include_full || include_partial
      return "only" if !include_full && include_partial

      include_partial ? true : false
    end

    def ensure_access_to_exports!
      return true if current_organization.enabled?("csv_exports") || current_user.superuser?

      raise_do_not_have_access!
    end
  end
end
