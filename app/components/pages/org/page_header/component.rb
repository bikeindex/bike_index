# frozen_string_literal: true

module Pages
  module Org
    module PageHeader
      # The eyebrow is the organization and the org menu group holding the current page, else
      # "Admin". Unlike UI::ActiveLink's links, nothing caches this, so the server can match the
      # page itself
      class Component < ApplicationComponent
        renders_one :actions

        # Pass a block in place of text: for a title that carries markup -- a badge, an id
        def initialize(organization:, current_user:, text: nil, subtitle: nil)
          @organization = organization
          @current_user = current_user
          @text = text
          @subtitle = subtitle
        end

        # Sets the tab title too, which HeaderTagHelper prefers to a controller's @page_title
        def before_render
          # The menu's links name the organization by its slug, a URL can by its id
          @path = request.path.sub(%r{\A/o/#{@organization.id}(?=/|\z)}, "/o/#{@organization.to_param}")
          @group = menu_group || translation(".admin")
          helpers.content_for(:page_title, translation(".tab_title", org_name: @organization.short_name, group: @group,
            title: Nokogiri::HTML.fragment(page_title.to_s).text.squish))
        end

        private

        def page_title = @text || content

        # A show page falls back to the group of the link it sits below: widening that link
        # would light it up on a sibling too (parking notifications' search on its new page)
        def menu_group
          items = UserServices::MenuItemsOrg.for(organization: @organization, current_user: @current_user)
          link = items.find { link?(it) && covers_page?(it) }
          return link[:eyebrow] if link

          groups = items.select { it[:type] == :group }
          (group_with(groups) { covers_page?(it) } || group_with(groups) { below_link?(it) })&.then { it[:eyebrow] || it[:label] }
        end

        def link?(item) = item[:type] == :link

        def group_with(groups) = groups.find { |group| group[:children].any? { link?(it) && yield(it) } }

        def covers_page?(link) = UI::ActiveLink::Component.from_item(link).covers_page?(@path, request.query_parameters)

        def below_link?(link) = @path.start_with?("#{UI::ActiveLink::Component.page_path(link[:path])}/")
      end
    end
  end
end
