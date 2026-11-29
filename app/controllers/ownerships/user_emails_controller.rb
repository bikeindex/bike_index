# frozen_string_literal: true

module Ownerships
  class UserEmailsController < ApplicationController
    before_action :force_html_response, only: %i[new]
    before_action :authenticate_user
    before_action :find_ownership

    def new
      render(Pages::Ownerships::UserEmails::New::Component.new(ownership: @ownership, bike: @bike, current_user:,
        other_account: User.merged_by_adding_email(@ownership.owner_email, user_id: current_user.id).present?))
    end

    def create
      user_email = current_user.user_emails.find_by(email: @ownership.owner_email)
      if user_email.present?
        user_email.send_confirmation_email
      else
        UserEmail.add_emails_for_user_id(current_user.id, @ownership.owner_email)
      end
      # Confirming the address picks this up, so the claim finishes
      store_return_to(ownership_path(@ownership))
      flash[:success] = translation(:confirmation_sent, email: @ownership.owner_email, bike_type: @bike.type)
      redirect_to RegistrationView.path(@bike, user: current_user, session:)
    end

    private

    # Anything else, ownerships#show claims it or says why not
    def find_ownership
      @ownership = Ownership.find(params[:ownership_id])
      unless claim_email_addable?(@ownership) && !@ownership.claimable_by?(current_user)
        return redirect_to(ownership_path(@ownership))
      end

      @bike = Bike.unscoped.find_id(@ownership.bike_id)
    end
  end
end
