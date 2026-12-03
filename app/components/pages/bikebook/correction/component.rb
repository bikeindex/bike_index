# frozen_string_literal: true

module Pages
  module Bikebook
    module Correction
      class Component < ApplicationComponent
        MODAL_ID = "bikebook-correction"
        FORM_ID = "bikebook-correction-form"

        def initialize(user: nil)
          @user = user
        end

        private

        # bikebook--correction fills in the page's vehicles, or swaps the current page into return_to, on click
        def trigger(text, color:, data: {}, **options)
          data = data.merge(action: [data[:action], "bikebook--correction##{@user ? "fill" : "signIn"}"].compact.join(" "))
          return render(UI::Button::Component.new(text:, color:, commandfor: MODAL_ID, command: "show-modal", data:, **options)) if @user

          render(UI::ButtonLink::Component.new(text:, color:, href: new_session_path(return_to: "#{bikebook_path}?modal_#{MODAL_ID}=1"), data:, **options))
        end
      end
    end
  end
end
