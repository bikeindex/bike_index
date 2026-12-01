# frozen_string_literal: true

module Pages
  module Org
    module HotSheetSettings
      class Component < ApplicationComponent
        def initialize(organization:, hot_sheet_configuration:)
          @organization = organization
          @hot_sheet_configuration = hot_sheet_configuration
        end

        private

        # tzinfo names, so hiddenFieldTimezone can select the browser's zone
        def timezone_options = ActiveSupport::TimeZone.all.sort.map { [it.to_s, it.tzinfo.name] }

        # hiddenFieldTimezone would overwrite a saved timezone with the browser's
        def timezone_class = @hot_sheet_configuration.id.present? ? nil : "hiddenFieldTimezone"

        def metric? = @hot_sheet_configuration.search_radius_metric_units?

        def radius_attribute = metric? ? :search_radius_kilometers : :search_radius_miles
      end
    end
  end
end
