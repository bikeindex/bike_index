# frozen_string_literal: true

module Pages
  module Donate
    module Hero
      # A donate page's h1 and lede, its content, in the column beside Pages::Donate::FormCard
      class Component < ApplicationComponent
        def initialize(headline:)
          @headline = headline
        end
      end
    end
  end
end
