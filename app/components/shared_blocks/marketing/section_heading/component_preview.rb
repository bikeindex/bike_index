# frozen_string_literal: true

module SharedBlocks
  module Marketing
    module SectionHeading
      class ComponentPreview < ApplicationComponentPreview
        # @!group Variants
        def default
          render(SharedBlocks::Marketing::SectionHeading::Component.new(
            heading: "Every bike in your city, in one searchable registry",
            intro: "Registrations from bike shops, schools and residents land in one place your staff can search."
          ))
        end

        def heading_only
          render(SharedBlocks::Marketing::SectionHeading::Component.new(heading: "Questions"))
        end
        # @!endgroup
      end
    end
  end
end
