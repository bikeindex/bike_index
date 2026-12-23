# frozen_string_literal: true

module EbikeRuleServices
  # What an officer sees on a bike, beside the spec of the Bike Book model they picked, if any. An answer left out,
  # or not sure, is the model's, so a pick alone checks as its spec. Speeds are the rules checker's answers: 21 is
  # a throttle over 20 mph, 29 assist over 28. as_described is nil while its speed or throttle is unknown
  class FieldCheck < Data.define(:place, :law, :spec, :spec_answers, :reported, :answers, :as_described, :rules)
    CHOICES = {pedals_work: %w[yes no unsure], throttle: %w[yes no unsure], label: %w[class_1 class_2 class_3 none unreadable]}.freeze
    SPEEDS = {throttle_speed: [20, 21], assist_speed: [20, 28, 29]}.freeze
    MAX_WATTS = 100_000

    class << self
      def from_params(params, place:)
        model = Lookup.from_params({vehicle_models: params[:vehicle_models]}, place:) if params[:vehicle_models].present?
        spec = model&.bike
        reported = CHOICES.to_h { |key, values| [key, params[key].to_s.presence_in(values)] }
          .merge(SPEEDS.to_h { |key, values| [key, params[key].to_s.to_i.presence_in(values)] })
          .merge(watts: params[:watts].to_s.to_i.clamp(..MAX_WATTS).then { it if it.positive? }).compact
        spec_answers = spec ? spec_answers(spec, model.details) : {}
        answers = spec_answers.merge(reported.reject { |_, value| value == "unsure" })
        law = StateLaws.find(place[:abbr]) if place
        as_described = described(answers, spec, spec_answers)
        rules = (law && as_described && answers[:pedals_work] != "no") ? Evaluator.rules(law:, bike: as_described) : []
        new(place:, law:, spec:, spec_answers:, reported:, answers:, as_described:, rules:)
      end

      private

      # A class is what has pedals; a Class 2's throttle that the catalog records no speed for goes to its 20 mph
      def spec_answers(spec, details)
        throttle = spec.throttle
        {pedals_work: ("yes" if spec.e_bike_class), throttle: throttle ? "yes" : "no",
         throttle_speed: (details[:throttle_speed] || (20 if spec.e_bike_class) if throttle),
         assist_speed: details[:top_speed], watts: details[:watts]}.compact
      end

      # The model's wattage, left as it was, stays its rating, or its peak where it has none, which no state caps
      def described(answers, spec, spec_answers)
        return if answers[:assist_speed].nil? || answers[:throttle].nil?

        throttle = answers[:throttle] == "yes"
        bike = Bike.manual(top_mph: answers[:assist_speed], watts: answers[:watts], throttle:, throttle_mph: (answers[:throttle_speed] if throttle))
        (spec && answers[:watts] == spec_answers[:watts]) ? bike.with(watts: spec.watts, peak_watts: spec.peak_watts) : bike
      end
    end

    # Every answer, "not sure" included, over the spec's
    def recorded_answers = spec_answers.merge(reported)

    def changed?(key) = spec_answers.key?(key) && reported.key?(key) && reported[key] != spec_answers[key]

    # As described, an e-bike under the state's law
    def qualifies? = as_described&.e_bike_class.present? && !pedals_missing? && verdict != :red

    def result_class
      return "not_e_bike" if pedals_missing?
      return "unknown" if as_described.nil?

      qualifies? ? "class_#{as_described.e_bike_class}" : "not_e_bike"
    end

    def manufacturer_class
      return if spec.nil?
      return "unknown" if spec.class_unknown

      spec.e_bike_class ? "class_#{spec.e_bike_class}" : "not_e_bike"
    end

    def label_class = answers[:label]&.[](/\Aclass_(\d)\z/, 1)&.to_i

    def mismatch_reasons
      return [] if spec.nil?

      [(:throttle_added if spec_answers[:throttle] == "no" && reported[:throttle] == "yes"),
        (:throttle_speed_over_spec if answers[:throttle] == "yes" && over_spec?(:throttle_speed)),
        (:assist_speed_over_spec if over_spec?(:assist_speed)),
        (:pedals_not_working if pedals_missing?),
        (:label_class_differs if label_class && spec.e_bike_class && spec.e_bike_classes.exclude?(label_class))].compact
    end

    def mismatch? = mismatch_reasons.any?

    # The classes the model is sold as that the bike, as described, has lost here - none where the model itself
    # isn't an e-bike under the state's law, which no modification explains
    def lost_classes
      return [] if !mismatch? || spec.e_bike_class.nil? || (law && Evaluator.verdict(Evaluator.rules(law:, bike: spec)) == :red)

      spec.stock_e_bike_classes - (qualifies? ? as_described.e_bike_classes : [])
    end

    # The row OfficerLookup records: no serial, nothing about the rider, and the state alone for the place
    def lookup_attributes
      {bikebook_model_id: spec&.bikebook_id, manufacturer_class:, answers: recorded_answers, result_class:,
       mismatch: mismatch?, mismatch_reasons: mismatch_reasons.map(&:to_s), no_label: answers[:label] == "none", region: place&.dig(:code)}
    end

    private

    def pedals_missing? = answers[:pedals_work] == "no"

    def verdict = Evaluator.verdict(rules)

    def over_spec?(key) = reported[key].present? && spec_answers[key].present? && reported[key] > spec_answers[key]
  end
end
