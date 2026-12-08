# frozen_string_literal: true

module Pages
  module Org
    module EducationCourse
      module PageForm
        # Adding or editing one page of a course, with the registrant's view of it below.
        class Component < ApplicationComponent
          def initialize(page:, admin: false, current_user: nil)
            @page = page
            @education_course = page.education_course
            @admin = admin
            @current_user = current_user
          end

          private

          # A new page has nothing to preview or delete yet
          def editing? = @page.persisted?

          def heading = editing? ? "Edit page" : "Add page"

          def form_url
            editing? ? page_path : EducationCoursePaths.pages(@education_course, admin: @admin)
          end

          def page_path = EducationCoursePaths.page(@page, admin: @admin)

          def course_path = EducationCoursePaths.edit(@education_course, admin: @admin)
        end
      end
    end
  end
end
