# frozen_string_literal: true

module Pages
  module Search
    module ResultViewSelect
      class Component < ApplicationComponent
        VIEW_ICONS = {cards: "icons/image.svg", list: "icons/list.svg"}.freeze
        KINDS = %i[radio toggle].freeze

        # kind: radio, icon chips submitting the search form; or toggle, labeled links to each of
        # Pages::Org::Search::Wrapper's views, built from search_params
        def initialize(result_view: nil, kind: :radio, search_params: {})
          @kind = KINDS.include?(kind) ? kind : KINDS.first
          @search_params = search_params
          @selected_result_view = toggle? ? result_view : SharedBlocks::SearchResults::Container::Component.permitted_result_view(result_view)
        end

        private

        def toggle? = @kind == :toggle

        def radio_entries
          SharedBlocks::SearchResults::Container::Component::RESULT_VIEW_COMPONENT.keys.map do |view|
            {value: view, label: icon_label(VIEW_ICONS.fetch(view), radio_label(view))}
          end
        end

        def toggle_entries
          Pages::Org::Search::Wrapper::Component::RESULT_VIEWS.map do |view|
            ComponentStructs::Shapes.entry(toggle_label(view), href: url_for(@search_params.merge(search_result_view: view)),
              active: @selected_result_view == view, data: {turbo_action: "advance"})
          end
        end

        # A literal key per branch, so i18n-tasks resolves them
        def radio_label(view)
          case view
          when :cards then translation(".cards_view")
          when :list then translation(".list_view")
          end
        end

        def toggle_label(view)
          case view
          when :table then translation(".view_table")
          when :list then translation(".view_list")
          when :cards then translation(".view_cards")
          end
        end

        # The chip is icon-only, so title carries the hint a visible label would - but not
        # inline_svg_tag's title:, whose <title> child would double the accessible name
        # against the sr-only span. aria-hidden keeps the tooltip mouse-only, so the title
        # isn't read out beside the text it repeats.
        def icon_label(icon, label)
          tag.span(title: label, aria: {hidden: true}) do
            helpers.inline_svg_tag(icon, class: "tw:block tw:h-5 tw:w-5")
          end + tag.span(label, class: "tw:sr-only")
        end
      end
    end
  end
end
