# frozen_string_literal: true

module Pages
  module Org
    module EditSticker
      class Component < ApplicationComponent
        def initialize(bike_sticker:, organization:, display_dev_info: false)
          @bike_sticker = bike_sticker
          @organization = organization
          @display_dev_info = display_dev_info
        end

        private

        def sticker_path(**params)
          organization_sticker_path(id: @bike_sticker.code, organization_id: @organization.to_param, **params)
        end

        def organization_bike_path(bike_id) = bike_path(bike_id, organization_id: @organization.to_param)

        def previous_bike_label
          Bike.find_by_id(@bike_sticker.previous_bike_id)&.title_string || @bike_sticker.previous_bike_id
        end

        def bike_sticker_updates = @bike_sticker.bike_sticker_updates.reorder(created_at: :desc)
      end
    end
  end
end
