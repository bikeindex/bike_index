# frozen_string_literal: true

module UI
  module Forms
    module TextEditor
      class ComponentPreview < ApplicationComponentPreview
        # @!group Sizes

        # Full multi-line editor (the default)
        def default
          {template: "ui/forms/text_editor/component_preview/default", locals: {size: :default}}
        end

        # Compact single-line editor (size: :single_line)
        def single_line
          {template: "ui/forms/text_editor/component_preview/default", locals: {size: :single_line}}
        end

        # Restricted toolbar -- only the buttons listed in toolbar_buttons: are shown
        def custom_toolbar
          {template: "ui/forms/text_editor/component_preview/default",
           locals: {size: :default, toolbar_buttons: %i[bold italic link undo redo]}}
        end

        # Uploads images by direct upload and embeds them (attachment_types:)
        def with_images
          {template: "ui/forms/text_editor/component_preview/default",
           locals: {size: :default, attachment_types: %w[image/jpeg image/png]}}
        end

        # @!endgroup
      end
    end
  end
end
