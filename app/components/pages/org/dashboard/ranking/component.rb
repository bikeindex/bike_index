# frozen_string_literal: true

module Pages
  module Org
    module Dashboard
      module Ranking
        # rows: {name:, detail:, count:}, most first. A nil count is one too small to show, which gets no bar
        # and no rank: ranking them would order counts the page hides, and they're often tied
        class Component < ApplicationComponent
          def initialize(rows:, two_columns: false)
            @rows = rows
            @two_columns = two_columns
          end

          private

          def ranked_rows
            shown, hidden = @rows.partition { it[:count] }
            shown.each.with_index(1).to_a + hidden.sort_by { [it[:name], it[:detail].to_s] }.map { [it, nil] }
          end

          def hidden? = @rows.any? { !it[:count] }

          def width(count) = "#{(count * 100.0 / @rows.first[:count]).round}%"

          def minimum = OrgServices::DashboardCounts::MINIMUM_SHOWN_COUNT
        end
      end
    end
  end
end
