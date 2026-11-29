# frozen_string_literal: true

module Pages
  module Admin
    module News
      module Form
        # A listicle passes its vignette fields as the content, in place of the body.
        # text_editor: edits the body in Lexxy rather than as markdown
        class Component < ApplicationComponent
          def initialize(form_builder:, blog:, text_editor: false)
            @form_builder = form_builder
            @blog = blog
            @text_editor = text_editor
          end

          private

          def blog_only_class = ("tw:hidden" if @blog.info?)

          def info_only_class = ("tw:hidden" unless @blog.info?)

          def content_tag_options = ContentTag.name_ordered.pluck(:name)

          # step: 60 rejects a value carrying seconds
          def post_date
            Binxtils::TimeParser.round(@blog.published_at || Time.current, "seconds")
          end

          def author_needs_personal_page? = @blog.user.userlink.blank?

          # Lexxy types an <img> already in the body image/*, and drops it unless that's permitted too
          def attachment_types = PublicImage::FILE_CONTENT_TYPES + ["image/*"]

          def images_subtitle
            pick = "Pick one as the primary image to show it on the homepage."
            @text_editor ? "Images added in the body are saved here too. #{pick}" : pick
          end

          def status_badge = UI::Badge::Component.new(**(@blog.published? ? {text: "Published", color: :success} : {text: "Draft"}))
        end
      end
    end
  end
end
