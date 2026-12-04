# frozen_string_literal: true

module SharedBlocks
  module MainContent
    module OrganizedDonationAsk
      class ComponentPreview < ApplicationComponentPreview
        def default
          organization = Organization.new(id: 1, name: "Example Bike Shop", kind: "bike_shop")
          render(SharedBlocks::MainContent::OrganizedDonationAsk::Component.new(current_organization: organization,
            controller_name: "registrations", action_name: "index"))
        end
      end
    end
  end
end
