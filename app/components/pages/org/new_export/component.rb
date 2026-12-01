# frozen_string_literal: true

module Pages
  module Org
    module NewExport
      # org--export-form shows the fields that apply to the kind of export checked. An Avery
      # export assigns stickers unless the initial sticker is left blank
      class Component < ApplicationComponent
        EXPANDER_CLASSES = "tw:mt-0.5 tw:justify-start tw:px-3 tw:py-2 tw:text-left tw:leading-tight tw:italic"

        def initialize(organization:, export:)
          @organization = organization
          @export = export
        end

        private

        def avery? = @organization.enabled?("avery_export")

        def bike_stickers? = @organization.enabled?("bike_stickers")

        def settings = @settings ||= ComponentStructs::OrgSearchSettings.new(organization: @organization)

        def time_fields
          [[:start_at, translation(".registered_after"), translation(".set_after_time")],
            [:end_at, translation(".registered_before"), translation(".set_before_time")]]
        end

        def show_custom_bike_ids? = @export.custom_bike_ids.present? || @export.only_custom_bike_ids
      end
    end
  end
end
