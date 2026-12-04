# frozen_string_literal: true

module Pages
  module Search
    module ResultViewSelect
      class ComponentPreview < ApplicationComponentPreview
        def default
          render(Pages::Search::ResultViewSelect::Component.new)
        end

        def toggle
          render(Pages::Search::ResultViewSelect::Component.new(result_view: :list, kind: :toggle))
        end
      end
    end
  end
end
