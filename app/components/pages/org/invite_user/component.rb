# frozen_string_literal: true

module Pages
  module Org
    module InviteUser
      # Template Dependency: Pages::Org::OrganizationRoleFields::Component
      # org--field-expander swaps the single email for the multiple emails textarea
      class Component < ApplicationComponent
        def initialize(organization:, organization_role:, multiple_emails_invited: nil)
          @organization = organization
          @organization_role = organization_role
          @multiple_emails_invited = multiple_emails_invited
        end

        private

        def display_multi_invite? = @multiple_emails_invited.present?

        def permitted_domain_alert_text
          translation(".signing_in_with_permitted_domain_html", email_suffix: "@#{@organization.user_email_domain}",
            org_name: @organization.short_name)
        end
      end
    end
  end
end
