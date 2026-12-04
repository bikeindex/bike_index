# frozen_string_literal: true

module SharedBlocks
  module MainContent
    module OrganizedDonationAsk
      # Asks a bike shop for the recommended donation, dismissible per organization for 30 days
      # TODO: Donating doesn't hide this - a shop that just gave sees the ask again until they
      # dismiss it. Shipped as-is on purpose; the plan is to make it aware of donations in 2027.
      class Component < ApplicationComponent
        REFERRAL_SOURCE = "shop-dashboard"

        def initialize(current_organization:, controller_name:, action_name:)
          @current_organization = current_organization
          @controller_name = controller_name
          @action_name = action_name
        end

        def render?
          [@controller_name, @action_name] == %w[registrations index] && @current_organization.bike_shop? &&
            request.cookies[cookie_name].blank?
        end

        private

        def cookie_name = "donation_ask_dismissed_org_#{@current_organization.id}"
      end
    end
  end
end
