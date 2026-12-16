# frozen_string_literal: true

module Pages
  module Identify
    module Check
      # Six questions about what the officer sees, pre-filled from the picked model's Bike Book spec. Each pre-filled
      # answer is tagged as Bike Book's until it's changed, and then shows the spec's answer under it. `flow` is the
      # lookup's place in the steps, which the result carries on
      class Component < ApplicationComponent
        def initialize(field_check:, flow:)
          @field_check = field_check
          @flow = flow
        end

        private

        def model = @field_check.spec

        def model_name = [model.make_and_model, model.first_year].join(" ")

        def questions
          [
            {key: :pedals_work, label: translation(".pedals_work"), entries: yes_no},
            {key: :throttle, label: translation(".throttle"), entries: yes_no},
            {key: :throttle_speed, label: translation(".throttle_speed"), entries: [mph(20), {value: 21, label: translation(".over_mph", mph: 20)}]},
            {key: :assist_speed, label: translation(".assist_speed"), entries: [mph(20), mph(28), {value: 29, label: translation(".over_28")}]}
          ]
        end

        def label_entries
          (1..3).map { {value: "class_#{it}", label: translation(".yes_class", n: it)} } +
            [{value: "none", label: translation(".no_label")}, {value: "unreadable", label: translation(".cant_read")}]
        end

        def yes_no
          [{value: "yes", label: translation(".answer_yes")}, {value: "no", label: translation(".answer_no")},
            {value: "unsure", label: translation(".not_sure")}]
        end

        def mph(mph) = {value: mph, label: translation(".mph", mph:)}

        def selected(key) = @field_check.reported[key] || @field_check.spec_answers[key]

        def spec(key) = @field_check.spec_answers[key]

        def spec_display(question)
          return translation(".watts", watts: number_with_delimiter(spec(:watts))) if question == :watts

          questions.find { it[:key] == question }[:entries].find { it[:value] == spec(question) }&.dig(:label)
        end

        def question_attributes(key, html_class)
          {class: "tw:group/question tw:rounded-lg tw:border tw:border-transparent tw:data-changed:border-yellow-400 " \
            "tw:data-changed:bg-yellow-50 tw:data-changed:p-3 tw:dark:data-changed:border-yellow-300/50 " \
            "tw:dark:data-changed:bg-yellow-300/25 #{html_class}",
           data: {"identify--check-target": "question", spec: spec(key), changed: (true if @field_check.changed?(key))}}
        end
      end
    end
  end
end
