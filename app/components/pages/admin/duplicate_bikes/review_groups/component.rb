# frozen_string_literal: true

module Pages
  module Admin
    module DuplicateBikes
      module ReviewGroups
        # The duplicate dashboard's page of snapshot groups. representatives: the groups' reference bikes by ID,
        # organizations: theirs by ID, pos_registration_matches: any of the groups' bikes are in
        class Component < ApplicationComponent
          def initialize(groups:, representatives:, organizations:, kind:, pos_registration_matches: [])
            @groups = groups
            @representatives = representatives
            @organizations = organizations
            @kind = kind
            @pos_registration_matches = pos_registration_matches
          end

          def group_matches(group)
            @pos_registration_matches.select { group["bike_ids"].include?(it.bike_id) || group["bike_ids"].include?(it.pos_bike_id) }
          end
        end
      end
    end
  end
end
