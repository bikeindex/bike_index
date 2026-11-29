# frozen_string_literal: true

module Pages
  module Admin
    module News
      module Form
        # A listicle passes its vignette fields as the content, in place of the body.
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

          def images_subtitle = "#{"Images added in the body are saved here too. " if @text_editor}Pick one as the primary image to show it on the homepage."

          def status_badge = UI::Badge::Component.new(**(@blog.published? ? {text: "Published", color: :success} : {text: "Draft"}))
        end
      end
    end
  end
end
