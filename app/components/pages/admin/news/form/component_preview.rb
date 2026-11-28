# frozen_string_literal: true

module Pages
  module Admin
    module News
      module Form
        class ComponentPreview < ApplicationComponentPreview
          def default
            blog = Blog.where(is_listicle: false).first
            return missing_notice("blog posts") if blog.blank?

            {template: "pages/admin/news/form/component_preview/default", locals: {blog:}}
          end
        end
      end
    end
  end
end
