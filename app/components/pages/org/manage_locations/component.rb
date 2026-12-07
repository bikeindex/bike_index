# frozen_string_literal: true

module Pages
  module Org
    module ManageLocations
      # Template Dependency: Pages::Org::LocationFields::Component
      class Component < ApplicationComponent
        def initialize(organization:, current_user:, current_country_id: nil)
          @organization = organization
          @current_user = current_user
          @current_country_id = current_country_id
        end

        private

        def form_data
          nested_fields = UI::Forms::NestedFields::Component::CONTROLLER
          {controller: "org--manage-locations",
           action: "#{nested_fields}:add->org--manage-locations#update #{nested_fields}:remove->org--manage-locations#update"}
        end
      end
    end
  end
end
