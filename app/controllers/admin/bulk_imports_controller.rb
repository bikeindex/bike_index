module Admin
  class BulkImportsController < Admin::BaseController
    include Binxtils::SortableTable

    before_action :find_bulk_import, only: [:show, :update]

    def index
      params[:page] || 1
      @per_page = permitted_per_page(default: 10)
      @render_chart = true
      @org_count = Binxtils::InputNormalizer.boolean(params[:search_org_count])
      @pagy, @bulk_imports = pagy(:countish, matching_bulk_imports.includes(:organization, :user, :ownerships)
        .reorder(sortable_order(BulkImport)), limit: @per_page, page: permitted_page)
    end

    def show
    end

    def new
      @bulk_import = BulkImport.new(organization_id: current_organization&.id, no_notify: params[:no_notify])
    end

    def update
      if params[:reprocess]
        @bulk_import.enqueue_job
        flash[:success] = "Bulk Import enqueued for processing"
      else
        flash[:error] = "Ooooops, can't do that, how the hell did you manage to?"
      end
      redirect_to admin_bulk_import_url(@bulk_import)
    end

    def create
      @bulk_import = BulkImport.new(permitted_parameters.merge(user_id: current_user.id))
      if @bulk_import.save
        flash[:success] = "Bulk Import created!"
        redirect_to admin_bulk_imports_url
      else
        flash[:error] = "Unable to create bulk import"
        render action: :new, status: :unprocessable_entity
      end
    end

    helper_method :matching_bulk_imports

    protected

    def permitted_parameters
      params.require(:bulk_import).permit(:organization_id, :file, :no_notify, :allow_duplicate)
    end

    def default_period
      "month"
    end

    def find_bulk_import
      @bulk_import = BulkImport.find(params[:id])
    end

    def sortable_columns
      %w[created_at progress user_id]
    end

    def error_kinds
      %w[failed file_error line_error no_error ascend_error]
    end

    def matching_bulk_imports
      return @matching_bulk_imports if defined?(@matching_bulk_imports)

      bulk_imports = BulkImport
      if params[:search_ascend] == "only_ascend"
        @only_ascend = true
        bulk_imports = bulk_imports.ascend
      elsif params[:search_ascend] == "not_ascend"
        @not_ascend = true
        bulk_imports = bulk_imports.not_ascend
      end

      if params[:search_errors].present?
        @search_errors = error_kinds.include?(params[:search_errors]) ? params[:search_errors] : "any_error"
        bulk_imports = if params[:search_errors] == "failed"
          bulk_imports.blocking_errors
        elsif params[:search_errors] == "file_error"
          bulk_imports.file_errors
        elsif params[:search_errors] == "line_error"
          bulk_imports.line_errors
        elsif params[:search_errors] == "no_error"
          bulk_imports.no_import_errors
        elsif params[:search_errors] == "ascend_error"
          bulk_imports.ascend_errors
        else
          bulk_imports.import_errors
        end
      end

      if BulkImport.progresses.include?(params[:search_progress])
        @progress = params[:search_progress]
        bulk_imports = bulk_imports.where(progress: @progress)
      else
        @progress = "all"
      end

      if params[:organization_id].present?
        bulk_imports = if current_organization.present?
          bulk_imports.where(organization_id: current_organization.id)
        else
          bulk_imports.where(organization_id: nil)
        end
      end
      @matching_bulk_imports = bulk_imports.where(created_at: @time_range)
    end
  end
end
