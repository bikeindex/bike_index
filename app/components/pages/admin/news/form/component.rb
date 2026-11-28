# frozen_string_literal: true

module Pages
  module Admin
    module News
      module Form
        # Pages::Admin::News::Options is the legacy layout's equivalent of the sidebar
        class Component < ApplicationComponent
          def initialize(form_builder:, blog:)
            @form_builder = form_builder
            @blog = blog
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

          def status_badge = @blog.published? ? UI::Badge::Component.new(text: "Published", color: :success) : UI::Badge::Component.new(text: "Draft", color: :gray)
        end
      end
    end
  end
end
