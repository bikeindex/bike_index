# frozen_string_literal: true

module Pages
  module Identify
    module Show
      # Picking a Bike Book model goes to its quick check, as scanning a Bike Index sticker goes to the bike. Any other
      # QR code shows its link before it's opened. `flow` is how the lookup came here, kept for the steps after it
      class Component < ApplicationComponent
        STATE_MODAL_ID = "identify-state"
        BIKE_INDEX_HOSTS = %w[bikeindex.org www.bikeindex.org].freeze

        def initialize(place:, detected:, outside_us:, manifest_url:, flow:)
          @place = place
          @detected = detected
          @outside_us = outside_us
          @manifest_url = manifest_url
          @flow = flow
        end

        private

        def state_options = EbikeRuleServices::Places.combobox_options(EbikeRuleServices::Places.us_states, country: "US")

        def hosts = BIKE_INDEX_HOSTS | [request.host]

        def state = @place&.dig(:code)

        def change_state_button(text)
          render(UI::Button::Component.new(text:, color: :link, commandfor: STATE_MODAL_ID, command: "show-modal"))
        end
      end
    end
  end
end
