# frozen_string_literal: true

module ComponentStructs
  # A dashboard figure beside the same figure a year earlier. previous_count is nil where
  # there's nothing to compare against (all time, or comparison switched off).
  # without_history: a figure younger than a year, which always reads as new
  PriorYearStat = Data.define(:count, :previous_count, :without_history) do
    def initialize(count:, previous_count: nil, without_history: false)
      super
    end

    def compared? = !previous_count.nil?

    # A percent against nothing is unbounded, so growth from an empty prior year reads as new
    def new? = compared? && (without_history || (previous_count.zero? && count.positive?))

    def down? = count < previous_count

    # One decimal under 10%, whole above it, with a real minus sign
    def percent_display
      percent = previous_count.zero? ? 0 : ((count - previous_count) * 100.0 / previous_count).abs
      magnitude = (percent < 10) ? format("%.1f", percent) : ActiveSupport::NumberHelper.number_to_delimited(percent.round)
      "#{down? ? "−" : "+"}#{magnitude}%"
    end
  end
end
