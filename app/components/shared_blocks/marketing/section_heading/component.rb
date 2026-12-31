# frozen_string_literal: true

module SharedBlocks
  module Marketing
    module SectionHeading
      # A marketing section's h2, with an optional intro below.
      # id: the h2's, for a control it labels
      class Component < ApplicationComponent
        def initialize(heading:, intro: nil, id: nil, html_class: nil)
          @heading = heading
          @intro = intro
          @id = id
          @html_class = html_class
        end
      end
    end
  end
end
