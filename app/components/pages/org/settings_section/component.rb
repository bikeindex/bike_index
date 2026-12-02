# frozen_string_literal: true

module Pages
  module Org
    module SettingsSection
      # A card of an organization's settings, titled in a column beside its fields from md up
      class Component < ApplicationComponent
        def initialize(title:, description: nil)
          @title = title
          @description = description
        end

        def call
          render(UI::Card::Component.new(additional_classes: "tw:gap-x-8 tw:sm:p-6 tw:md:grid tw:md:grid-cols-3")) do
            safe_join([
              tag.div(render(UI::Header::Component.new(text: @title, subtitle: @description, tag: :h2, html_class: "uncap tw:mt-0"))),
              tag.div(content, class: "tw:max-w-xl tw:md:col-span-2 tw:*:last:mb-0")
            ])
          end
        end
      end
    end
  end
end
