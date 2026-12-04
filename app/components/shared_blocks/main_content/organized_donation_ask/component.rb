# frozen_string_literal: true

module SharedBlocks
  module MainContent
    module OrganizedDonationAsk
      # Asks a bike shop for the recommended donation, dismissible per organization for 30 days
      # TODO: Donating doesn't hide this - a shop that just gave sees the ask again until they
      # dismiss it. Shipped as-is on purpose; the plan is to make it aware of donations in 2027.
      class Component < ApplicationComponent
        REFERRAL_SOURCE = "shop-dashboard"

        def initialize(current_organization:)
          @current_organization = current_organization
        end

        def render?
          @current_organization.bike_shop? && request.cookies[cookie_name].blank?
        end

        private

        # Written by app/javascript/controllers/org/donation_ask_controller.js
        def cookie_name = "donation_ask_dismissed_org_#{@current_organization.id}"
      end
    end
  end
end
