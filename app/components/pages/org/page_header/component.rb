# frozen_string_literal: true

module Pages
  module Org
    module PageHeader
      # The eyebrow is the org menu group holding the current page. Unlike UI::ActiveLink's
      # links, nothing caches this, so the server can match the page itself
      class Component < ApplicationComponent
        # Buttons beside the title, which wrap below it when there isn't room
        renders_one :actions

        # Pass a block in place of text: for a title that carries markup -- a badge, an id
        def initialize(organization:, current_user:, text: nil, subtitle: nil)
          @organization = organization
          @current_user = current_user
          @text = text
          @subtitle = subtitle
        end

        # A show page sits below a link that covers only its own index, so a group whose link
        # the page is under stands in when no link covers it -- widening the link would light
        # up a sibling (parking notifications' search covering its new page)
        def before_render
          groups = UserServices::MenuItemsOrg.for(organization: @organization, current_user: @current_user)
            .select { it[:type] == :group }
          @eyebrow = (group_with(groups) { covers_page?(it) } || group_with(groups) { below_link?(it) })&.dig(:label)
        end

        private

        def page_title
          @text.presence || content.presence || raise(ArgumentError, "text: or block content is required")
        end

        def group_with(groups, &) = groups.find { |group| group[:children].any?(&) }

        def covers_page?(item) =
          item[:type] == :link && UI::ActiveLink::Component.from_item(item).covers_request?(request)

        def below_link?(item) = item[:type] == :link &&
          UI::ActiveLink::Component.covers?("#{UI::ActiveLink::Component.page_path(item[:path])}/**", request.path)
      end
    end
  end
end
