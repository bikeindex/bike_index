# frozen_string_literal: true

module Pages
  module Org
    module EducationCourse
      module Edit
        # The drag-to-reorder page list and the course-wide settings form.
        class Component < ApplicationComponent
          def initialize(education_course:, admin: false, current_user: nil)
            @education_course = education_course
            @admin = admin
            @current_user = current_user
            @editable = education_course.draft?
          end

          private

          def pages
            @pages ||= @education_course.education_course_pages.to_a
          end

          def new_page_path = EducationCoursePaths.new_page(@education_course, admin: @admin)

          def course_path = EducationCoursePaths.course(@education_course, admin: @admin)
        end
      end
    end
  end
end
