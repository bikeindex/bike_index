module Admin
  class BugReportsController < Admin::BaseController
    include Binxtils::SortableTable
    include Admin::TokenAccessible

    token_accessible :index, :show, :update, :assign_tags, :email

    USER_STATUS_FILTERS = {"member" => "Only members", "invoiced_organization" => "Only invoiced org",
                           "invoiced_organization_staff" => "Only invoiced org staff",
                           "banned" => "Only banned users", "not_banned" => "Only not banned users"}.freeze
    STATUS_FILTER_ALL = "all"
    STATUS_FILTER_INVESTIGATE = "investigate"
    FEEDBACK_TYPE_FILTER_ANY = "any"

    before_action :find_bug_report, only: %i[show update]

    def index
      @per_page = permitted_per_page(default: 50)
      # Only the JSON serializes images, and only the table reads the rest
      bug_reports = if request.format.json?
        matching_bug_reports.with_attached_images.includes(:feedback)
      else
        matching_bug_reports.includes(:feedback, :reply_notifications, user: %i[membership_active email_bans_active])
      end
      @pagy, @collection = pagy(:countish,
        bug_reports.reorder(sortable_order(BugReport)),
        limit: @per_page,
        page: permitted_page)

      respond_to do |format|
        format.html
        format.json do
          render json: {bug_reports: @collection.map { bug_report_json(it) }}
                     .merge(page: @pagy.page, per_page: @per_page, total_count: @pagy.count)
        end
      end
    end

    def show
      respond_to do |format|
        format.html
        format.json do
          replies = @bug_report.replies.map { it.as_json(only: %w[id kind email from_name body created_at]) }
          render json: {bug_report: bug_report_json(@bug_report).merge("replies" => replies)}
        end
      end
    end

    def update
      if @bug_report.update(permitted_params)
        respond_to do |format|
          format.html { redirect_to admin_bug_report_path(@bug_report), flash: {success: "Bug report updated"} }
          format.json { render json: {bug_report: bug_report_json(@bug_report)} }
        end
      else
        errors = @bug_report.errors.full_messages
        respond_to do |format|
          format.html do
            flash.now[:error] = errors.to_sentence
            render :show, status: :unprocessable_entity
          end
          format.json { render json: {errors:}, status: :unprocessable_entity }
        end
      end
    end

    def assign_tags
      new_tags = BugReport.normalized_tags(params[:tags])
      if new_tags.any? && params[:bug_reports_selected].present?
        bug_reports = BugReport.where(id: params[:bug_reports_selected].keys)
        bug_reports.each { it.update(tags: it.tags + new_tags) }
        flash[:success] = "Added tags to #{bug_reports.count} bug #{"report".pluralize(bug_reports.count)}"
      else
        flash[:error] = "Select a tag and at least one bug report"
      end
      redirect_back(fallback_location: admin_bug_reports_path)
    end

    # The reply is created here, so a retried job reuses its notification rather than sending again
    def email
      message = params[:email_message].to_s.strip
      bug_reports = BugReport.where(id: selected_ids(:bug_reports_selected)).to_a
      unless message.present? && bug_reports.any?
        error = "Write a message and select at least one bug report"
        return respond_to do |format|
          format.html { redirect_back(fallback_location: admin_bug_reports_path, flash: {error:}) }
          format.json { render json: {errors: [error]}, status: :unprocessable_entity }
        end
      end

      bug_report_replies = bug_reports.map do |bug_report|
        notification = Notification.create!(kind: :bug_report_reply, notifiable: bug_report, user: current_user,
          message_channel_target: bug_report.email)
        bug_report.replies.create!(kind: :outbound, email: bug_report.email, body: message, notification:)
      end
      EmailJobs::BugReportReplyJob.perform_bulk(bug_report_replies.map { [it.id] })
      respond_to do |format|
        format.html do
          redirect_back(fallback_location: admin_bug_reports_path,
            flash: {success: "Emailing #{bug_reports.size} bug report #{"sender".pluralize(bug_reports.size)}"})
        end
        format.json { render json: {emailed_bug_report_ids: bug_reports.map(&:id)} }
      end
    end

    # Chips carry the value verbatim - the combobox removes a selection by the text as typed
    def tag_chips
      render :tag_chips, formats: :turbo_stream, locals: {tags: params[:combobox_values].to_s.split(",")}
    end

    helper_method :matching_bug_reports, :searchable_tags, :tag_combobox_options, :searchable_receivers,
      :user_status_filters, :status_filters, :status_only_filters, :receiver_filter_name, :searchable_feedback_types,
      :feedback_type_filter_name

    def searchable_tags
      @searchable_tags ||= BugReport.all_tags
    end

    def tag_combobox_options
      searchable_tags.map { {display: it, value: it, content: helpers.render(Atoms::Admin::Badges::BugReportTag::Component.new(tag: it))} }
    end

    def searchable_receivers
      @searchable_receivers ||= BugReport.all_receivers
    end

    def receiver_filter_name
      return "All receivers" if @searched_receiver.blank?

      "To: #{BugReport.display_receiver(@searched_receiver)}"
    end

    def searchable_feedback_types
      @searchable_feedback_types ||= Feedback.where(id: BugReport.select(:feedback_id)).distinct.pluck(:feedback_type).compact.sort
    end

    def feedback_type_filter_name
      return "All feedback types" if @searched_feedback_type.blank?
      return "Only feedback" if @searched_feedback_type == FEEDBACK_TYPE_FILTER_ANY

      "Feedback: #{Feedback.kind_humanized(@searched_feedback_type)}"
    end

    def user_status_filters
      USER_STATUS_FILTERS
    end

    # Ordered value => label. "Status: investigate" and "All" sit above the per-status options
    def status_filters
      {STATUS_FILTER_INVESTIGATE => "Status: investigate", STATUS_FILTER_ALL => "All"}
        .merge(status_only_filters)
    end

    def status_only_filters
      BugReport.statuses.keys.index_with { |status| "Only #{BugReport.status_display(status)}" }
    end

    protected

    def sortable_columns
      %w[created_at received_at updated_at email receiver user_id github_pull_request status].freeze
    end

    def earliest_period_date
      Time.at(1783296000) # 2026-07-06 - bug reports introduced
    end

    def matching_bug_reports
      bug_reports = BugReport.all
      @searched_tags = BugReport.normalized_tags(params[:search_tag])
      bug_reports = bug_reports.with_tag(@searched_tags) if @searched_tags.any?
      @searched_receiver = params[:search_receiver]
      bug_reports = filter_by_receiver(bug_reports)
      @searched_feedback_type = params[:search_feedback_type]
      bug_reports = filter_by_feedback_type(bug_reports)
      bug_reports = bug_reports.where(user_id: params[:user_id]) if params[:user_id].present?
      # The table shows "#4064", so a search can carry the hash
      pull_request = params[:search_pull_request].to_s.delete("^0-9")
      bug_reports = bug_reports.where(github_pull_request: pull_request) if pull_request.present?
      bug_reports = bug_reports.where("email ILIKE ?", "%#{EmailNormalizer.normalize(params[:search_email])}%") if params[:search_email].present?
      @searched_user_status = params[:search_user_status] if USER_STATUS_FILTERS.key?(params[:search_user_status])
      bug_reports = filter_by_user_status(bug_reports)
      bug_reports = filter_by_status(bug_reports)
      bug_reports = bug_reports.text_search(params[:query]) if params[:query].present?
      bug_reports.where(created_at: @time_range)
    end

    def filter_by_receiver(bug_reports)
      return bug_reports if @searched_receiver.blank?

      bug_reports.where(receiver: @searched_receiver)
    end

    def filter_by_feedback_type(bug_reports)
      return bug_reports if @searched_feedback_type.blank?
      return bug_reports.where.not(feedback_id: nil) if @searched_feedback_type == FEEDBACK_TYPE_FILTER_ANY

      bug_reports.where(feedback_id: Feedback.where(feedback_type: @searched_feedback_type).select(:id))
    end

    # Explicit scopes rather than a dynamic key, so no user input reaches the query
    def filter_by_user_status(bug_reports)
      case @searched_user_status
      when "member" then bug_reports.member
      when "invoiced_organization" then bug_reports.invoiced_organization
      when "invoiced_organization_staff" then bug_reports.invoiced_organization_staff
      when "banned" then bug_reports.sender_email_banned
      when "not_banned" then bug_reports.sender_not_email_banned
      else bug_reports
      end
    end

    def filter_by_status(bug_reports)
      @searched_status = status_filters.key?(params[:search_status]) ? params[:search_status] : STATUS_FILTER_INVESTIGATE
      case @searched_status
      when STATUS_FILTER_ALL then bug_reports
      when STATUS_FILTER_INVESTIGATE then bug_reports.investigate
      else bug_reports.where(status: @searched_status)
      end
    end

    private

    def find_bug_report
      @bug_report = BugReport.find(params[:id])
    end

    # Dropping an unknown status rather than letting the enum raise on assignment
    def permitted_params
      permitted = params.require(:bug_report).permit(:github_pull_request, :status, :tags, tags: [])

      BugReport.statuses.key?(permitted[:status]) ? permitted : permitted.except(:status)
    end

    def bug_report_json(bug_report)
      bug_report.as_json(only: %w[id user_id feedback_id email from_name receiver subject body tags status github_pull_request
        is_member is_invoiced_organization is_invoiced_organization_staff received_at created_at updated_at])
        .merge("feedback_hash" => bug_report.feedback&.feedback_hash, "images" => bug_report.images.map { image_json(it) })
    end

    # BlobUrl serves the CDN rather than a signed redirect, so the url doesn't expire
    def image_json(image)
      {filename: image.filename.to_s, byte_size: image.byte_size,
       content_type: image.content_type, url: BlobUrl.for(image.blob)}
    end
  end
end
