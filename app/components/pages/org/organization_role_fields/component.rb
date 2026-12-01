# frozen_string_literal: true

module Pages
  module Org
    module OrganizationRoleFields
      # The role radios, on the invite and edit member pages
      class Component < ApplicationComponent
        def initialize(form_builder:)
          @form_builder = form_builder
        end

        def call
          render(UI::Forms::Group::Component.new(form_builder: @form_builder, attribute: :role,
            label_text: translation(".role_type"), optional_badge: false, horizontal: true)) do
            render(UI::Forms::RadioButtonGroup::Component.new(name: "#{@form_builder.object_name}[role]", kind: :toggle,
              selected: @form_builder.object.role || "member", entries: roles))
          end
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
