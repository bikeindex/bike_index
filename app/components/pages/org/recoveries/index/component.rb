# frozen_string_literal: true

module Pages
  module Org
    module Recoveries
      module Index
        class Component < ApplicationComponent
          DISTANCES = [5, 10, 25, 50, 100, 250].freeze
          DEFAULT_DISTANCE = 25
          FORM_ID = "recoveries_filters"

          def self.permitted_distance(distance)
            DISTANCES.include?(distance.to_i) ? distance.to_i : DEFAULT_DISTANCE
          end

          def self.permitted_result_view(result_view)
            view = result_view&.to_sym
            Pages::Org::Search::Wrapper::Component::RESULT_VIEWS.include?(view) ? view : :list
          end

          def initialize(organization:, current_user:, recoveries:, pagy:, distance:, only_organization:, organized_bike_ids:,
            result_view:, period:, start_time:, end_time:, sortable_search_params:, params:)
            @organization = organization
            @current_user = current_user
            @recoveries = recoveries
            @pagy = pagy
            @distance = distance
            @only_organization = only_organization
            @organized_bike_ids = organized_bike_ids.to_set
            @result_view = self.class.permitted_result_view(result_view)
            @period = period
            @start_time = start_time
            @end_time = end_time
            @sortable_search_params = sortable_search_params
            @params = params
          end

          private

          def distance_filterable? = @organization.search_coordinates_set?

          def distance_options
            options_for_select(DISTANCES.map { [translation(".distance_miles", count: it), it] }, @distance)
          end

          def organization_location
            address_record = @organization.default_address_record
            [address_record&.city, address_record&.region].compact_blank.join(", ")
          end

          def list_classes
            if @result_view == :cards
              SharedBlocks::SearchResults::BikeCard::Component::LIST_CLASSES
            else
              SharedBlocks::SearchResults::BikeListItem::Component::LIST_CLASSES
            end
          end

          def distance_text(stolen_record)
            return if !distance_filterable? || stolen_record.latitude.blank?

            miles = Geocoder::Calculations.distance_between(@organization.search_coordinates,
              stolen_record.to_coordinates, units: :mi).round
            return translation(".under_a_mile_away") if miles.zero?

            translation(".miles_away_html", number: number_display(miles))
          end

          def organized?(stolen_record) = @organized_bike_ids.include?(stolen_record.bike_id)

          def sort_state
            ComponentStructs::SortState.new(sort: "recovered_at", direction: "desc")
          end
        end
      end
    end
  end
end
