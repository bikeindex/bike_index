# frozen_string_literal: true

module Pages
  module Org
    module OrganizationRoleFields
      # The role radios, on the invite and edit member pages
      class Component < ApplicationComponent
        def initialize(form_builder:)
          @form_builder = form_builder
        end

        private

        def roles
          [
            {value: "admin", label: role_label(translation(".admin"), translation(".admin_access"))},
            {value: "member", label: role_label(translation(".member"), translation(".member_access"))},
            {value: "member_no_bike_edit", label: role_label(translation(".member_no_bikes"), translation(".member_no_bikes_access"))}
          ]
        end

        def role_label(name, description)
          safe_join([tag.span(name, class: "tw:block tw:text-sm"),
            tag.span(description, class: "tw:block tw:font-normal tw:whitespace-normal")]).to_s
        end
      end
    end
  end
end
