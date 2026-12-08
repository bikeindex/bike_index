# frozen_string_literal: true

module Pages
  module Org
    module OrganizationRoleFields
      class Component < ApplicationComponent
        def initialize(form_builder:)
          @form_builder = form_builder
        end

        def call
          label_id = @form_builder.field_id(:role, :label)
          render(Pages::Org::SettingsSection::Component.new(title: translation(".role"))) do
            safe_join([content, tag.span(translation(".role_type"), id: label_id, class: "twlabel"),
              tag.div(role: "radiogroup", "aria-labelledby": label_id) do
                render(UI::Forms::RadioButtonGroup::Component.new(name: @form_builder.field_name(:role), kind: :toggle,
                  selected: @form_builder.object.role || "member", entries: roles))
              end])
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
            tag.span(description, class: "tw:block tw:font-normal tw:whitespace-normal")])
        end
      end
    end
  end
end
