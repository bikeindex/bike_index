# frozen_string_literal: true

module Pages
  module Org
    module LocationFields
      # One location's fields for UI::Forms::NestedFields, on Pages::Org::ManageLocations.
      # org--manage-locations shows and hides the checkboxes and the remove button
      class Component < ApplicationComponent
        def initialize(form_builder:, organization:, current_country_id: nil)
          @form_builder = form_builder
          @organization = organization
          @location = form_builder.object
          @current_country_id = current_country_id
        end

        private

        def stimulus_target(name) = {"org--manage-locations-target": name}

        def address_record = @location.find_or_build_address_record(current_country_id: @current_country_id)
      end
    end
  end
end
