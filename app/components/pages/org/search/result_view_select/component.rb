# frozen_string_literal: true

module Pages
  module Org
    module Search
      module ResultViewSelect
        class Component < ApplicationComponent
          # entries: ComponentStructs::Shapes' entries, one per result view
          def initialize(entries:)
            @entries = entries
          end
        end
      end
    end
  end
end
