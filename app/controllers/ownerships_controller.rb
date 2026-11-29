class OwnershipsController < ApplicationController
  before_action :find_ownership
  before_action :confirm_user_from_claim_token
  before_action :authenticate_user_and_set_flash

  def show
    bike = Bike.unscoped.find_id(@ownership.bike_id)
    if @ownership.claimable_by?(current_user)
      if @ownership.current
        @ownership.mark_claimed(current_user)
        flash[:success] = translation(:you_claimed_it, bike_type: bike.type)
        redirect_to edit_bike_url(bike)
      else
        flash[:error] = translation(:no_longer_your_bike, bike_type: bike.type)
        redirect_to RegistrationView.path(bike, user: current_user, session:)
      end
    else
      flash[:error] = if @ownership.claim_token?(params[:t])
        other_account = User.merged_by_adding_email(@ownership.owner_email, user_id: current_user.id)
        {translation_key: other_account ? :signed_in_with_other_account : :signed_in_with_other_email,
         url: new_ownership_user_email_path(@ownership, t: params[:t]), translation_args: {bike_type: bike.type}}
      else
        translation(:not_your_bike, bike_type: bike.type)
      end
      redirect_to RegistrationView.path(bike, user: current_user, session:)
    end
  end

  private

  def authenticate_user_and_set_flash
    if @ownership&.bike.blank?
      authenticate_user(translation_key: :cannot_find_bike)
    elsif @ownership&.user.present?
      authenticate_user(translation_key: :owner_already_has_account,
        translation_args: {bike_type: @ownership.bike.type})
    else
      authenticate_user(translation_key: :create_account_to_claim, sign_up_not_in: true,
        translation_args: {bike_type: @ownership.bike.type})
    end
  end

  def find_ownership
    @ownership = Ownership.find(params[:id])
  end
end
