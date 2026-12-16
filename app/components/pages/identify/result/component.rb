# frozen_string_literal: true

module Pages
  module Identify
    module Result
      # A picked model's Bike Book spec beside what the officer reported, or without one, the bike as described.
      # It says what doesn't match and what the bike would be as described, but never that it's illegal: a phone
      # can't confirm a modification. The registry check and Send to Bike Book post back with the lookup's uuid, the
      # one row they update
      class Component < ApplicationComponent
        TILE_CLASSES = "tw:flex tw:flex-col tw:gap-0.5 tw:rounded-md tw:bg-gray-50 tw:p-3 tw:dark:bg-gray-900"
        EYEBROW_CLASSES = "tw:text-xs tw:font-bold tw:tracking-[.08em] tw:text-gray-600 tw:uppercase tw:dark:text-gray-400"

        def initialize(field_check:, search:, flow:, answers:, signed_in:)
          @field_check = field_check
          @search = search
          @flow = flow
          @answers = answers
          @signed_in = signed_in
        end

        private

        def model = @field_check.spec

        def place = @field_check.place

        def state = place&.dig(:name)

        def edit_href = identify_check_path(@flow.merge(@answers))

        def model_line = [model.make_and_model, model.first_year].join(" · ")

        def class_heading
          classes = model ? model.stock_e_bike_classes.compact : (@field_check.as_described.e_bike_classes if @field_check.qualifies?)
          if classes.present?
            translation(".class_ebike", n: classes.to_sentence)
          elsif model ? model.class_unknown : @field_check.result_class == "unknown"
            translation(".class_unknown")
          else
            translation(".not_an_ebike")
          end
        end

        # [label, value] pairs: the model's own specs, or the answers
        def tiles
          if model
            [[translation(".motor"), watts_display(model.motor_watts)],
              [translation(".throttle"), throttle_display(model.throttle ? "yes" : "no", model.throttle_mph)],
              [translation(".pedal_assist"), assist_display(model.top_assist_mph)],
              [translation(".pedals"), pedals_display(model.e_bike_class && "yes")]]
          else
            answers = @field_check.answers
            [[translation(".motor"), watts_display(answers[:watts])],
              [translation(".throttle"), throttle_display(answers[:throttle], answers[:throttle_speed])],
              [translation(".pedal_assist"), assist_display(answers[:assist_speed])],
              [translation(".pedals"), pedals_display(answers[:pedals_work])]]
          end
        end

        def watts_display(watts) = watts ? translation(".watts", watts: number_with_delimiter(watts)) : translation(".not_known")

        # 21 is over 20, as the quick check answers it
        def throttle_display(throttle, mph)
          case throttle
          when "no" then translation(".none")
          when "yes"
            if mph.nil?
              translation(".answer_yes")
            elsif mph > 20 && !model
              translation(".yes_over_mph", mph: 20)
            else
              translation(".yes_to_mph", mph: number_with_delimiter(mph))
            end
          else translation(".not_known")
          end
        end

        # 29 is over 28, as the quick check answers it
        def assist_display(mph)
          if mph.nil?
            translation(".not_known")
          elsif mph > 28 && !model
            translation(".over_mph", mph: 28)
          else
            translation(".to_mph", mph: number_with_delimiter(mph))
          end
        end

        def pedals_display(pedals_work)
          case pedals_work
          when "yes" then translation(".working")
          when "no" then translation(".not_working")
          else translation(".not_known")
          end
        end

        def mismatches
          spec, reported = @field_check.spec_answers, @field_check.reported
          @field_check.mismatch_reasons.map do |reason|
            case reason
            when :throttle_added then translation(".reported_throttle_added")
            when :throttle_speed_over_spec then translation(".reported_throttle_speed", mph: 20, spec: number_with_delimiter(spec[:throttle_speed]))
            when :assist_speed_over_spec
              translation(".reported_assist_speed", reported: assist_speed_answer(reported[:assist_speed]), spec: assist_speed_answer(spec[:assist_speed]))
            when :pedals_not_working then translation(".reported_pedals")
            else translation(".reported_label", n: @field_check.label_class, spec: model.stock_e_bike_classes.to_sentence)
            end
          end
        end

        def assist_speed_answer(mph) = (mph > 28) ? translation(".over_mph", mph: 28).downcase : translation(".mph", mph:)

        def wouldnt_qualify
          n = @field_check.lost_classes.to_sentence(two_words_connector: translation(".or"), last_word_connector: translation(".or"))
          state ? translation(".wouldnt_qualify_in", n:, state:) : translation(".wouldnt_qualify", n:)
        end

        # The model's class, or the class as described where there's no model
        def rules_class = model ? model.e_bike_class : (@field_check.as_described&.e_bike_class if @field_check.qualifies?)

        def rules_heading
          if rules_class
            translation(".class_rules_here", n: rules_class)
          elsif !model && @field_check.result_class == "not_e_bike"
            translation(".non_ebike_rules_here")
          else
            translation(".rules_here")
          end
        end

        def rules
          return [] unless place

          if rules_class
            EbikeRuleServices::StateLaws.e_bike_top_rules(place[:abbr], e_bike_class: rules_class)
          elsif @field_check.result_class == "not_e_bike"
            EbikeRuleServices::StateLaws.emoto_rules(place[:abbr])
          else
            []
          end
        end

        # What, as described, keeps it from being an e-bike here
        def failed_rule_notes
          return [] if @field_check.law.nil?

          @field_check.rules.select { it[:status] == :fail }.map do |row|
            render(Pages::EbikeRules::RuleNote::Component.new(row:, law: @field_check.law, bike: @field_check.as_described, state: place))
          end
        end

        # The rules checker with the model, or the details as described, as that page reads them
        def state_rules_href
          answers = @field_check.answers
          query = if model
            {vehicle_models: model.bikebook_id}
          elsif @field_check.as_described
            {manual: 1, top_speed: answers[:assist_speed], throttle: (answers[:throttle] == "yes") ? 1 : 0,
             throttle_speed: (answers[:throttle_speed] if answers[:throttle] == "yes"), watts: answers[:watts]}.compact
          end
          ReadableQuery.path(ebike_rules_place_path(*place[:code].split("-")), query || {})
        end

        def label_display
          case @field_check.answers[:label]
          when "none" then translation(".no_label")
          when "unreadable" then translation(".cant_read")
          when nil then translation(".not_known")
          else translation(".class_n", n: @field_check.label_class)
          end
        end

        # Plain text for an officer's own report; nothing here is kept
        def report_text
          lines = model ? [[translation(".copy_make"), model.manufacturer_name], [translation(".copy_model"), model.model], [translation(".copy_year"), model.first_year],
            [translation(".copy_bike_book_class"), class_heading]] : [[translation(".copy_searched"), @search]]
          lines += [[translation(".copy_as_described"), described_display], [translation(".copy_top_assist"), tiles[2].last],
            [translation(".copy_motor"), tiles[0].last], [translation(".copy_throttle"), tiles[1].last], [translation(".copy_label"), label_display],
            [translation(".copy_mismatch"), mismatches.join(" ").presence], [translation(".copy_state"), state]]
          lines.filter_map { |label, value| "#{label}: #{value}" if value.present? }.join("\n")
        end

        def described_display
          case @field_check.result_class
          when "unknown" then translation(".class_unknown")
          when "not_e_bike" then translation(".not_an_ebike")
          else translation(".class_ebike", n: @field_check.as_described.e_bike_classes.to_sentence)
          end
        end

        def sent_rows
          answers = [tiles[1].last, translation(".pedals_answer", pedals: tiles[3].last.downcase), tiles[2].last, tiles[0].last]
          [[translation(".searched"), @search], [translation(".label"), label_display], [translation(".answers"), answers.join(" · ")],
            [translation(".location"), state]].select(&:last)
        end

        def stolen_intro = model ? translation(".stolen_intro") : translation(".stolen_intro_no_model")
      end
    end
  end
end
