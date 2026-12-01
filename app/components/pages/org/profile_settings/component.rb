# frozen_string_literal: true

module Pages
  module Org
    module ProfileSettings
      class Component < ApplicationComponent
        def initialize(organization:)
          @organization = organization
        end

        private

        def kind_options = Organization.user_creatable_kinds.map { [Organization.kind_humanized(it), it] }

        def identity_locked? = @organization.paid_money? || @organization.created_at < 1.month.ago

        def auto_user_email = @organization.auto_user&.email
      end
    end
  end
end
