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

        private

        def eyebrow
          UserServices::MenuItemsOrg.for(organization: @organization, current_user: @current_user)
            .find { |item| item[:type] == :group && item[:children].any? { covers_page?(it) } }&.dig(:label)
        end

        def covers_page?(item)
          item[:type] == :link && covers_path?(item) && covers_params?(item)
        end

        def covers_path?(item)
          Array.wrap(item[:match_paths].presence || item[:path]).any? do |pattern|
            UI::ActiveLink::Component.covers?(UI::ActiveLink::Component.page_path(pattern), request.path)
          end
        end

        # A nil among the values is the param absent, as UI::ActiveLink reads it
        def covers_params?(item)
          item[:match_params].to_h.all? do |param, values|
            [values].flatten.map(&:to_s).include?(request.query_parameters[param.to_s].to_s)
          end
        end
      end
    end
  end
end
