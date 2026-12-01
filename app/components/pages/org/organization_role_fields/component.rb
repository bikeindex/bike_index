# frozen_string_literal: true

module Pages
  module Org
    module OrganizationRoleFields
      # The role radios, on Pages::Org::InviteUser and Pages::Org::EditUser
      class Component < ApplicationComponent
        def initialize(form_builder:)
          @form_builder = form_builder
        end

        private

        def roles
          [
            {value: "admin", label: translation(".admin_of_organization"), description: translation(".admin_access")},
            {value: "member", label: translation(".member_of_organization"), description: translation(".member_access")},
            {value: "member_no_bike_edit", label: translation(".member_no_bikes"), description: translation(".member_no_bikes_access")}
          ]
        end
      end
    end
  end
end
