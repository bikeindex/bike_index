# frozen_string_literal: true

module UI
  module Forms
    module HorizontalRow
      # A horizontal UI::Forms::Group's row, for what isn't one labeled input: a checkbox or a
      # submit under the fields, or a value or a set of fields beside a label
      class Component < ApplicationComponent
        # beside_input lines the label up with an input's text rather than a line of plain text
        renders_one :label, ->(id: nil, beside_input: false, &block) do
          tag.span(id:, class: class_names("twlabel tw:sm:text-right", "tw:sm:pt-2": beside_input), &block)
        end

        def initialize(wrapper_class: nil, html_options: {})
          @wrapper_class = wrapper_class || "tw:mb-6"
          @html_options = html_options
        end

        # The content sets the label slot, so it's captured before label? is read
        def call
          field = content
          tag.div(**@html_options, class: class_names(@wrapper_class, "tw:gap-x-8 tw:sm:grid tw:sm:grid-cols-3")) do
            safe_join([label, tag.div(field, class: class_names("tw:max-w-md tw:sm:col-span-2", "tw:sm:col-start-2": !label?))])
          end
        end
      end
    end
  end
end
