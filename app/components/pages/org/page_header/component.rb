# frozen_string_literal: true

module Pages
  module Org
    module PageHeader
      # The eyebrow is the org menu group holding the current page. Unlike UI::ActiveLink's
      # links, nothing caches this, so the server can match the page itself
      class Component < ApplicationComponent
        def initialize(organization:, current_user:, text:)
          @organization = organization
          @current_user = current_user
          @text = text
        end

        def before_render
          @eyebrow = UserServices::MenuItemsOrg.for(organization: @organization, current_user: @current_user)
            .find { |item| item[:type] == :group && item[:children].any? { covers_page?(it) } }&.dig(:label)
        end

        private

        def covers_page?(item) =
          item[:type] == :link && UI::ActiveLink::Component.from_item(item).covers_request?(request)
      end
    end
  end
end
