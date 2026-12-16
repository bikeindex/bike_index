# frozen_string_literal: true

module Pages
  module Identify
    module Wrapper
      # A phone-width column under an "Officer" tag, with a link back a step. Named for a home screen, which officers
      # save it to. wide: room on a desktop for two columns
      class Component < ApplicationComponent
        def initialize(back_href: nil, back_text: nil, wide: false)
          @back_href = back_href
          @back_text = back_text
          @wide = wide
        end

        private

        def width_classes = @wide ? "tw:max-w-md tw:md:max-w-xl tw:lg:max-w-5xl" : "tw:max-w-md tw:md:max-w-xl"
      end
    end
  end
end
