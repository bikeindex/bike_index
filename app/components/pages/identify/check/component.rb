# frozen_string_literal: true

module Pages
  module Identify
    module Check
      # `flow` is the lookup's place in the steps, which the result carries on
      class Component < ApplicationComponent
        def initialize(field_check:, flow:)
          @field_check = field_check
          @flow = flow
        end

        private

        def model = @field_check.spec

        def model_name = [model.make_and_model, model.first_year].join(" ")

        def questions
          @questions ||= [
            {key: :pedals_work, label: translation(".pedals_work"), entries: yes_no},
            {key: :throttle, label: translation(".throttle"), entries: yes_no},
            {key: :throttle_speed, label: translation(".throttle_speed"), entries: [mph(20), {value: 21, label: translation(".over_mph", mph: 20)}]},
            {key: :assist_speed, label: translation(".assist_speed"), entries: [mph(20), mph(28), {value: 29, label: translation(".over_28")}]}
          ]
        end

        def label_entries
          (1..3).map { {value: "class_#{it}", label: translation(".class_n", n: it)} } +
            [{value: "none", label: translation(".no_label")}, {value: "unreadable", label: translation(".cant_read")}]
        end

        def yes_no
          [{value: "yes", label: translation(".answer_yes")}, {value: "no", label: translation(".answer_no")},
            {value: "unsure", label: translation(".not_sure")}]
        end

        def mph(mph) = {value: mph, label: translation(".mph", mph:)}

        def selected(key) = @field_check.reported[key] || @field_check.spec_answers[key]

        def spec(key) = @field_check.spec_answers[key]

        # Bike Book's until the question is changed
        def spec_tags
          safe_join([
            tag.span(render(UI::Badge::Component.new(text: translation(".bike_book"), color: :notice)), class: "tw:group-data-changed/question:hidden"),
            tag.span(render(UI::Badge::Component.new(text: translation(".you_changed_this"), color: :warning)),
              class: "tw:hidden tw:group-data-changed/question:inline")
          ])
        end

        # Bike Book's answer, shown once the question is changed from it
        def spec_note(key)
          return if spec(key).nil?

          value = (key == :watts) ? translation(".watts", watts: number_with_delimiter(spec(:watts))) :
            questions.find { it[:key] == key }[:entries].find { it[:value] == spec(key) }&.dig(:label)
          tag.p(translation(".spec_lists", value:),
            class: "tw:hidden tw:text-[13px] tw:text-gray-700 tw:group-data-changed/question:block tw:dark:text-gray-300")
        end

        # A throttle's speed is only asked once it has one
        def question_attributes(key)
          display = (key == :throttle_speed) ? "tw:hidden tw:group-has-[[name=throttle][value='yes']:checked]/check:flex" : "tw:flex"
          {class: "tw:group/question tw:flex-col tw:gap-2 tw:rounded-lg tw:border tw:border-transparent tw:data-changed:border-yellow-400 " \
            "tw:data-changed:bg-yellow-50 tw:data-changed:p-3 tw:dark:data-changed:border-yellow-300/50 " \
            "tw:dark:data-changed:bg-yellow-300/25 #{display}",
           data: {"identify--check-target": "question", spec: spec(key), changed: (true if @field_check.changed?(key))}}
        end
      end
    end
  end
end
