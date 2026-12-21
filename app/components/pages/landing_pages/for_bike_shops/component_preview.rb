# frozen_string_literal: true

module Pages
  module LandingPages
    module ForBikeShops
      class ComponentPreview < ApplicationComponentPreview
        def default
          render(SharedBlocks::Marketing::Wrapper::Component.new(page: Pages::LandingPages::ForBikeShops::Component.new(recovery_displays: RecoveryDisplay.all)))
        end
      end
    end
  end
end
