# frozen_string_literal: true

module Pages
  module Admin
    module Users
      module Summary
        class ComponentPreview < ApplicationComponentPreview
          def default
            render(Pages::Admin::Users::Summary::Component.new(user: lookbook_user, active: :edit))
          end
        end
      end
    end
  end
end
