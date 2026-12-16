# frozen_string_literal: true

module Pages
  module Identify
    module Check
      module Tags
        # A pre-filled answer's tag: Bike Book's, until its question is changed
        class Component < ApplicationComponent
          def call
            safe_join([
              tag.span(render(UI::Badge::Component.new(text: translation(".bike_book"), color: :notice)), class: "tw:group-data-changed/question:hidden"),
              tag.span(render(UI::Badge::Component.new(text: translation(".you_changed_this"), color: :warning)),
                class: "tw:hidden tw:group-data-changed/question:inline")
            ])
          end
        end
      end
    end
  end
end
