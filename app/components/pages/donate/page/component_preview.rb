# frozen_string_literal: true

module Pages
  module Donate
    module Page
      class ComponentPreview < ApplicationComponentPreview
        def default
          render(SharedBlocks::Marketing::Wrapper::Component.new(page: Pages::Donate::Page::Component.new(stripe_prices:,
            recovery_displays: RecoveryDisplay.with_photo.limit(4))))
        end

        # From a major gift link, or a newsletter's "donate $500"
        def initial_amount
          render(SharedBlocks::Marketing::Wrapper::Component.new(page: Pages::Donate::Page::Component.new(stripe_prices:, recovery_displays: [], initial_amount: "500")))
        end

        private

        def stripe_prices = StripePrice.active_for(Currency.default)
      end
    end
  end
end
