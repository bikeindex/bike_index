module Organized
  class StickersController < Organized::BaseController
    include Binxtils::SortableTable

    before_action :ensure_access_to_bike_stickers! # Because this checks ensure_admin
    before_action :find_bike_sticker, only: %i[edit update]
    before_action :ensure_sticker_for_current_organization, only: %i[edit update]
    before_action :force_html_response, only: %i[edit]

    def index
      @per_page = permitted_per_page
      @pagy, @bike_stickers = pagy(:countish, searched.includes(:bike)
        .reorder(sortable_order(BikeSticker)), limit: @per_page, page: permitted_page)
    end

    def show
      redirect_to edit_organization_sticker_path(params[:id], organization_id: params[:organization_id])
    end

    def edit
      render Pages::Org::EditSticker::Component.new(bike_sticker: @bike_sticker, organization: current_organization,
        display_dev_info: display_dev_info?)
    end

    # This is exactly the same as BikeStickersController#update - except the redirect is different
    def update
      bike_id = params[:bike_id].present? ? params[:bike_id] : params.dig(:bike_sticker, :bike_id)
      @bike_sticker.claim_if_permitted(user: current_user, bike: bike_id, organization: current_organization)
      if @bike_sticker.errors.any?
        flash[:error] = @bike_sticker.errors.full_messages.to_sentence
      else
        flash[:success] = "#{@bike_sticker.kind.titleize} #{@bike_sticker.code} - #{@bike_sticker.claimed? ? "claimed" : "unclaimed"}"
        if @bike_sticker.bike.present?
          redirect_to(RegistrationView.path(@bike_sticker.bike_id, user: current_user, session:)) && return
        end
      end
      redirect_back(
        fallback_location: edit_organization_sticker_path(
          organization_id: current_organization.to_param,
          id: @bike_sticker.code
        )
      )
    end

    private

    def sortable_columns
      %w[created_at claimed_at code_integer]
    end

    def bike_sticker_code
      params.dig(:bike_sticker, :code) || params[:id]
    end

    def find_bike_sticker
      bike_sticker = BikeSticker.lookup_with_fallback(bike_sticker_code, organization_id: current_organization.id, user: current_user)
      # use the loosest lookup
      @bike_sticker = bike_sticker if bike_sticker.present?
      return @bike_sticker if @bike_sticker.present?

      flash[:error] = translation(:unable_to_find_sticker, bike_sticker: bike_sticker_code)
      redirect_to(organization_stickers_path(organization_id: current_organization.to_param)) && return
    end

    def searched
      searched_codes = current_organization.bike_stickers
      if params[:search_bike].present?
        searched_codes = searched_codes.claimed.where(bike_id: Bike.friendly_find(params[:search_bike])&.id)
      elsif params[:search_claimedness] && params[:search_claimedness] != "all"
        searched_codes = (params[:search_claimedness] == "claimed") ? searched_codes.claimed : searched_codes.unclaimed
      end
      searched_codes.sticker_code_search(params[:query])
    end

    def ensure_access_to_bike_stickers!
      return true if current_organization.enabled?("bike_stickers") || current_user.superuser?

      raise_do_not_have_access!
    end

    def ensure_sticker_for_current_organization
      return true unless @bike_sticker.claimed?
      return true if [@bike_sticker.organization_id, @bike_sticker.secondary_organization_id]
        .include?(current_organization.id)

      flash[:error] = translation(:not_your_organizations_sticker, bike_sticker: @bike_sticker.code)
      redirect_back(fallback_location: organization_stickers_path(organization_id: current_organization.to_param)) && return
    end
  end
end
