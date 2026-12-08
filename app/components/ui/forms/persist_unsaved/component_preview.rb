# frozen_string_literal: true

module UI
  module Forms
    module PersistUnsaved
      class ComponentPreview < ApplicationComponentPreview
        # Type in the field to show it
        def default
          {template: "ui/forms/persist_unsaved/component_preview/default"}
        end
      end
    end
  end
end
