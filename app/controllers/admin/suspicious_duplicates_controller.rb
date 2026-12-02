module Admin
  class SuspiciousDuplicatesController < Admin::BaseController
    include Binxtils::SortableTable

    def index
      @per_page = permitted_per_page(default: 50)
      @pagy, @collection = pagy(:countish,
        SuspiciousDuplicate.where(created_at: @time_range).includes(:bike, :stolen_bike, :user, :confirmer)
          .reorder(sortable_order(SuspiciousDuplicate)),
        limit: @per_page,
        page: permitted_page)
    end

    # The confirm page a suspicious duplicate's URL opens
    def new
      @suspicious_duplicate = build_suspicious_duplicate
      @suspicious_duplicate.validate if @suspicious_duplicate.bike.present? && @suspicious_duplicate.stolen_bike.present?
    end

    def create
      suspicious_duplicate = build_suspicious_duplicate
      if suspicious_duplicate.save
        flash[:success] = "Hid the registration and emailed its owner"
        redirect_to admin_suspicious_duplicates_path
      else
        flash[:error] = suspicious_duplicate.errors.full_messages.to_sentence
        redirect_to new_admin_suspicious_duplicate_path(bike_id: params[:bike_id], stolen_bike_id: params[:stolen_bike_id])
      end
    end

    # The registration can be unhidden and deleted again
    def destroy
      suspicious_duplicate = SuspiciousDuplicate.find(params[:id])
      suspicious_duplicate.destroy!
      suspicious_duplicate.bike.update(marked_user_unhidden: true)
      flash[:success] = "Removed, and unhid the registration"
      redirect_to admin_suspicious_duplicates_path
    end

    protected

    def sortable_columns = %w[created_at]

    def earliest_period_date = Time.at(1796083200) # 2026-12-01 - suspicious duplicates introduced

    private

    def build_suspicious_duplicate
      bike = Bike.unscoped.find_by(id: params[:bike_id])
      SuspiciousDuplicate.new(bike:, stolen_bike: Bike.unscoped.find_by(id: params[:stolen_bike_id]), user: bike&.user,
        confirmer: current_user)
    end
  end
end
