module Admin
  class MailSnippetsController < Admin::BaseController
    include Binxtils::SortableTable

    before_action :find_snippet, except: [:index, :new, :create]
    before_action :find_organizations, only: [:new, :edit, :create, :update]

    def index
      @per_page = permitted_per_page
      @pagy, @mail_snippets = pagy(:countish, matching_mail_snippets.reorder(sortable_order(MailSnippet))
        .includes(:organization), limit: @per_page, page: permitted_page)
    end

    def show
      return redirect_to(edit_admin_mail_snippet_url(@mail_snippet)) unless @mail_snippet.newsletter?

      render html: CustomerMailer.newsletter(user: current_user, mail_snippet: @mail_snippet).message.body.decoded.html_safe
    end

    def edit
    end

    def update
      if @mail_snippet.update(permitted_parameters)
        flash[:success] = "Snippet Saved!"
        redirect_to edit_admin_mail_snippet_url(@mail_snippet)
      else
        render action: :edit, status: :unprocessable_entity
      end
    end

    def new
      @mail_snippet = MailSnippet.new
    end

    def create
      @mail_snippet = MailSnippet.new(permitted_parameters)
      if @mail_snippet.save(context: :admin_create)
        flash[:success] = "Snippet Created!"
        redirect_to edit_admin_mail_snippet_url(@mail_snippet)
      else
        render action: :new, status: :unprocessable_entity
      end
    end

    helper_method :matching_mail_snippets

    protected

    def sortable_columns
      %w[created_at organization_id updated_at kind]
    end

    def matching_mail_snippets
      return @matching_mail_snippets if defined?(@matching_mail_snippets)

      matching_mail_snippets = MailSnippet
      if MailSnippet.kinds.include?(params[:search_kind])
        @search_kind = params[:search_kind]
        matching_mail_snippets = matching_mail_snippets.where(kind: @search_kind)
      else
        @search_kind = "all"
      end
      if current_organization.present?
        matching_mail_snippets = matching_mail_snippets.where(organization_id: current_organization.id)
      end
      @matching_mail_snippets = matching_mail_snippets.where(created_at: @time_range)
    end

    def permitted_parameters
      params.require(:mail_snippet).permit(:kind,
        :subject,
        :organization_id,
        :body,
        :is_enabled,
        :doorkeeper_app_id)
    end

    def find_snippet
      @mail_snippet = MailSnippet.find(params[:id])
    end

    def find_organizations
      @organizations = Organization.all
    end
  end
end
