# frozen_string_literal: true

module Pages
  module Identify
    module Wrapper
      # A phone-width column under an "Officer" tag, with a link back a step. Named for a home screen, which officers
      # save it to
      class Component < ApplicationComponent
        def initialize(back_href: nil, back_text: nil)
          @back_href = back_href
          @back_text = back_text
        end
      end
    end
  end
end
