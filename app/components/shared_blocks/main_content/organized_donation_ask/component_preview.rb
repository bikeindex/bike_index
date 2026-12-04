# frozen_string_literal: true

module SharedBlocks
  module MainContent
    module OrganizedDonationAsk
      class ComponentPreview < ApplicationComponentPreview
        def default
          render(Component.new(current_organization: Organization.new(id: 1, name: "Example Bike Shop", kind: "bike_shop"),
            controller_name: "registrations", action_name: "index"))
        end
      end
    end
  end
end
