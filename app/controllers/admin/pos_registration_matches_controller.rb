module Admin
  class PosRegistrationMatchesController < Admin::BaseController
    include Binxtils::SortableTable

    MAX_CREATE_BIKES = 50

    def index
      @per_page = permitted_per_page(default: 50)
      @pagy, @collection = pagy(:countish,
        matching_pos_registration_matches.admin_table_includes.reorder(sortable_order(PosRegistrationMatch)),
        limit: @per_page,
        page: permitted_page)
    end

    # Matches registrations from before matching existed as registering would: the owner is emailed to ask, or one
    # the shop registered to another email is merged. Stolen history and the other review reasons still hold it
    def create
      bike_ids = Array(params[:bike_ids]).flat_map { it.to_s.split(",") }.filter_map { Integer(it, exception: false) }.uniq
      if bike_ids.size > MAX_CREATE_BIKES
        flash[:error] = "#{bike_ids.size} registrations are too many to match at once"
        return redirect_back(fallback_location: admin_pos_registration_matches_path)
      end

      bike_ids.each do |bike_id|
        # Registrations from before duplicate grouping may not be grouped by serial yet, which matching needs
        BikeJobs::DuplicateBikeFinderJob.new.perform(bike_id)
        BikeJobs::PosRegistrationMatchFinderJob.new.perform(bike_id)
      end
      results = PosRegistrationMatch.where(bike_id: bike_ids).map { match_result(it) }.tally
      if results.any?
        flash[:success] = "Shop registration matches: #{results.map { |result, count| "#{count} #{result}" }.join(", ")}"
      else
        flash[:notice] = "No match: none is an owner's registration within a year after a shop registered the serial"
      end
      redirect_back(fallback_location: admin_pos_registration_matches_path)
    end

    helper_method :matching_pos_registration_matches

    protected

    def sortable_columns
      %w[created_at updated_at status merged_at]
    end

    def earliest_period_date
      Time.at(1793491200) # 2026-11-01 - POS registration matches introduced
    end

    def match_result(match)
      return "held for review" unless match.merge_candidate?
      return "asking the owner" if match.pending?

      match.merging? ? "merging" : match.status
    end

    def matching_pos_registration_matches
      matches = PosRegistrationMatch.all
      @searched_bucket = params[:search_bucket].presence_in(PosRegistrationMatch::BUCKETS)
      matches = matches.public_send(@searched_bucket) if @searched_bucket.present?
      @searched_reason = params[:search_reason] if PosRegistrationMatch::REVIEW_REASONS.key?(params[:search_reason])
      matches = matches.with_review_reason(@searched_reason) if @searched_reason.present?
      @searched_status = params[:search_status] if PosRegistrationMatch.statuses.key?(params[:search_status])
      matches = matches.where(status: @searched_status) if @searched_status.present?
      if params[:user_id].present?
        matches = matches.where(bike_id: Ownership.current.where(user_id: user_subject&.id || params[:user_id]).select(:bike_id))
      end
      matches.where(created_at: @time_range)
    end
  end
end
