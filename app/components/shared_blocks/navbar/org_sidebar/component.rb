# frozen_string_literal: true

module SharedBlocks
  module Navbar
    module OrgSidebar
      # The organization admin sidebar. It stands in for the whole navbar on every page a
      # member with a passive organization sees, so it carries their account links too.
      class Component < ApplicationComponent
        # Template Dependency: SharedBlocks::Navbar::AccountMenu::Component
        COLLAPSE_BREAKPOINT = 1100
        MOBILE_BREAKPOINT = 760
        # A product's logo, where a row shows it in place of a line icon - filled in the row's color, as the icons are stroked
        LOGOS = {"bikebook" => "logos/bikebook.svg"}.freeze

        # A top-level row -- the group toggles and the leaf links share it, so they stay
        # the same height as each other
        ROW = "tw:mx-2 tw:flex tw:items-center tw:gap-[11px] tw:rounded-[11px] tw:px-3 tw:py-[9px] " \
          "tw:text-sm tw:leading-tight tw:font-bold tw:group-data-[collapsed=true]/sidebar:justify-center tw:max-[760px]:py-3.5"
        ROW_HOVER = "tw:hover:bg-gray-100 tw:dark:hover:bg-white/2"
        # A link goes current off the aria-current the is-active variant already reads
        ROW_CURRENT = "tw:is-active:bg-blue-50 tw:is-active:text-blue-600 tw:is-active:dark:bg-blue-600/5 tw:is-active:dark:text-blue-400"
        # A group toggle goes current while its group holds that link, open or not -- not
        # is-active, which an open group's toggle also gets. Important so hover can't gray it,
        # the way is-active's sort order keeps it from graying a link
        GROUP_CURRENT = "tw:group-has-[[aria-current]]/nav-group:bg-blue-50! " \
          "tw:group-has-[[aria-current]]/nav-group:text-blue-600 tw:group-has-[[aria-current]]/nav-group:dark:bg-blue-600/5! tw:group-has-[[aria-current]]/nav-group:dark:text-blue-400 " \
          "tw:active:bg-blue-50 tw:active:text-blue-600 tw:active:dark:bg-blue-600/5 tw:active:dark:text-blue-400"
        ROW_RESTING = "tw:twtext-color"

        # A row inside a group, indented past its parent's icon
        CHILD = "tw:mx-2 tw:block tw:rounded-[10px] tw:py-2 tw:pr-3 tw:pl-11 tw:text-[13.5px] " \
          "tw:font-bold tw:leading-tight tw:max-[760px]:py-3.5"
        CHILD_RESTING = "tw:text-purple-500 tw:dark:text-purple-300"

        # The tracked-out gray ADMIN PANEL caption, beside the logo and above the org's name
        ADMIN_PANEL = "tw:text-[10.5px] tw:font-bold tw:tracking-[0.14em] tw:text-gray-400"

        # One bar of the hamburgler, which folds into an X while the menu is open
        BAR = "tw:h-0.5 tw:w-5 tw:rounded-sm tw:bg-gray-900 tw:transition-all " \
          "tw:duration-200 tw:dark:bg-gray-100"

        # TODO: #4185 - remove old_register_view when removing the legacy org new bike iframe
        def initialize(organization:, current_user:, old_register_view: false)
          @organization = organization
          @current_user = current_user
          @old_register_view = old_register_view
        end

        def render?
          @organization.present? && @current_user.present?
        end

        private

        def items
          @items ||= UserServices::MenuItemsOrg.for(organization: @organization,
            current_user: @current_user, old_register_view: @old_register_view)
        end

        def account_menu
          SharedBlocks::Navbar::AccountMenu::Component.new(current_user: @current_user,
            current_organization: @organization, button_class: account_button_class)
        end

        def first_group
          @first_group ||= items.find { |item| item[:type] == :group }
        end

        def row_class
          [ROW, ROW_HOVER, "tw:no-underline", ROW_RESTING, ROW_CURRENT].join(" ")
        end

        def group_row_class
          [ROW, ROW_HOVER, ROW_RESTING, GROUP_CURRENT].join(" ")
        end

        def child_class
          [CHILD, "tw:no-underline tw:hover:text-blue-600 tw:dark:hover:text-blue-400", CHILD_RESTING, ROW_CURRENT].join(" ")
        end

        # Replaces UI::Button's classes entirely -- this trigger is a sidebar row, not a button.
        # The chevron is the dropdown's own, so collapsing hides it by class rather than by slot
        def account_button_class
          "tw:flex tw:w-full tw:items-center tw:gap-2.5 tw:rounded-[11px] tw:px-2.5 tw:py-2 " \
            "tw:group-data-[collapsed=true]/sidebar:justify-center " \
            "tw:group-data-[collapsed=true]/sidebar:[&_.twdropdown-chevron]:hidden " \
            "#{ROW_HOVER} tw:aria-expanded:bg-gray-100 tw:dark:aria-expanded:bg-white/2"
        end

        def avatar_url
          return @avatar_url if defined?(@avatar_url)

          @avatar_url = OrgServices::Displayer.avatar?(@organization) ? @organization.avatar.url(:medium) : nil
        end

        def icon(name, html_class:)
          logo = LOGOS[name]
          helpers.inline_svg_tag(logo || "icons/#{name}.svg", class: [html_class, ("tw:[&_path]:fill-current" if logo)].compact.join(" "))
        end
      end
    end
  end
end
