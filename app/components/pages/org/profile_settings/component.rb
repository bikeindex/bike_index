# frozen_string_literal: true

module Pages
  module Org
    module ProfileSettings
      class Component < ApplicationComponent
        def initialize(organization:, current_user:)
          @organization = organization
          @current_user = current_user
        end

        private

        def kind_options = Organization.user_creatable_kinds.map { [Organization.kind_humanized(it), it] }

        def identity_locked? = @organization.paid_money? || @organization.created_at < 1.month.ago

        def all_locked? = identity_locked? && @organization.block_short_name_edit?

        def contact_link = link_to("gavin@bikeindex.org", "mailto:gavin@bikeindex.org", class: "twlink")

        def auto_user_email = @organization.auto_user&.email
      end
    end
  end
end
