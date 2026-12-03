# frozen_string_literal: true

module Atoms
  module Admin
    module Badges
      module UserEventKind
        class ComponentPreview < ApplicationComponentPreview
          def default
            render_with_template(template: "atoms/admin/badges/user_event_kind/component_preview/default",
              locals: {kinds: UserEvent.kinds.keys})
          end
        end
      end
    end
  end
end
