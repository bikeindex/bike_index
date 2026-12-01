# frozen_string_literal: true

module Pages
  module Org
    module EditUser
      # Template Dependency: Pages::Org::OrganizationRoleFields::Component
      class Component < ApplicationComponent
        def initialize(organization:, organization_role:)
          @organization = organization
          @organization_role = organization_role
        end

        private

        def user = @organization_role.user

        def role_path = organization_user_path(id: @organization_role.id, organization_id: @organization.to_param)
      end
    end
  end
end
