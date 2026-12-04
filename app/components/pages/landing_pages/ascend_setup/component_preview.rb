# frozen_string_literal: true

module Pages
  module LandingPages
    module AscendSetup
      class ComponentPreview < ApplicationComponentPreview
        def default
          render(SharedBlocks::Marketing::Wrapper::Component.new(page: Pages::LandingPages::AscendSetup::Component.new))
        end

        def with_shop
          render(SharedBlocks::Marketing::Wrapper::Component.new(page: Pages::LandingPages::AscendSetup::Component.new(has_shop: true)))
        end
      end
    end
  end
end
