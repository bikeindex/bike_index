# frozen_string_literal: true

module Pages
  module Org
    module Dashboard
      module PriorYear
        # The same blue pill whichever way the figure moved: red is reserved for theft, and
        # fewer thefts is good news, so the arrow alone carries the direction
        class Component < ApplicationComponent
          # prefix: a currency symbol, kept on the prior value
          def initialize(stat:, prefix: nil)
            @stat = stat
            @prefix = prefix
          end

          def render? = @stat&.compared?
        end
      end
    end
  end
end
