# frozen_string_literal: true

module SharedBlocks
  module MainContent
    module Organized
      # The organization admin shell - the content column SharedBlocks::Navbar::OrgSidebar sits
      # beside, and the organization-wide alerts above it
      class Component < ApplicationComponent
        # :full has no gutter - the register flow supplies its own full-bleed shell. :fluid has no max width
        PAGE_WIDTHS = {%w[registrations new] => :full, %w[parking_notifications new] => :full,
                       %w[registrations settings] => :page, %w[bulk_imports show] => :fluid}.freeze
        FLUID_CONTROLLERS = %w[parking_notifications impound_records impound_claims graduated_notifications
          model_audits recoveries registrations].freeze

        def initialize(current_organization:, current_user:, show_general_alert:, controller_name:, action_name:)
          @current_organization = current_organization
          @current_user = current_user
          @show_general_alert = show_general_alert
          @controller_name = controller_name
          @action_name = action_name
        end

        private

        def email_link = link_to("gavin@bikeindex.org", "mailto:gavin@bikeindex.org", class: "twlink-underlined")

        def page = [@controller_name, @action_name]

        def dashboard? = page == %w[registrations index]

        def width = PAGE_WIDTHS.fetch(page) { FLUID_CONTROLLERS.include?(@controller_name) ? :fluid : :page }
      end
    end
  end
end
