# frozen_string_literal: true

module Pages
  module Org
    module Dashboard
      module Ranking
        # rows: {name:, detail:, count:}, most first. A nil count is one too small to show, which gets no bar
        class Component < ApplicationComponent
          def initialize(rows:, two_columns: false)
            @rows = rows
            @two_columns = two_columns
          end

          private

          def width(count) = "#{(count * 100.0 / @rows.first[:count]).round}%"

          def fewer_than = translation(".fewer_than", count: OrgServices::DashboardCounts::MINIMUM_SHOWN_COUNT)
        end
      end
    end
  end
end
