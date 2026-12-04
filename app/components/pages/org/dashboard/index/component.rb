# frozen_string_literal: true

module Pages
  module Org
    module Dashboard
      module Index
        # One page in four versions, picked by the organization's kind. A version's optional
        # blocks are listed in BLOCKS; registrations, courses, theft and recovery, and the
        # month chart are on every one.
        class Component < ApplicationComponent
          # Template Dependency: UI::Chart::Component
          FORM_ID = "dashboard_filters"
          CARD_HEADING_CLASSES = "tw:font-header tw:text-[22px] tw:font-bold tw:normal-case"
          LABEL_CLASSES = "tw:text-[13px] tw:font-bold tw:tracking-[0.06em] tw:text-gray-600 tw:uppercase tw:dark:text-gray-400"

          BLOCKS = {
            university: %i[motorized stickers parking_notifications impounded staff_time climate],
            police: %i[impounded],
            city: %i[motorized climate],
            bike_shop: %i[motorized registered_at_sale top_brands]
          }.freeze

          STAFF_MINUTES = {registrations: 4, stickers: 1, parking_notifications: 6, stolen: 15, exports: 30}.freeze
          # EPA figures for a typical passenger car
          CO2_KG_PER_CAR_MILE = 0.4
          CO2_TONS_PER_CAR_YEAR = 4.6
          CLIMATE_MILES_PER_BIKE = 500
          CLIMATE_CAR_TRIP_SHARE = 50

          class << self
            def version(organization)
              case organization.kind
              when "school" then :university
              when "law_enforcement" then :police
              when "bike_shop" then :bike_shop
              else :city
              end
            end

            def blocks(organization) = BLOCKS.fetch(version(organization))

            # A university always sees its own registrations. The area needs the organization's
            # location, and is what regional_bike_counts pays for
            def area?(organization)
              version(organization) != :university && organization.regional? && organization.search_coordinates_set?
            end

            def permitted_distance(distance, organization)
              distance.to_i.positive? ? distance.to_i : organization.search_radius_miles.round
            end
          end

          def initialize(organization:, current_user:, period:, start_time:, end_time:, area:, distance:,
            only_organization:, compare:, stats:, details:, months:)
            @organization = organization
            @current_user = current_user
            @period = period
            @start_time = start_time
            @end_time = end_time
            @area = area
            @distance = distance
            @only_organization = only_organization
            @compare = compare
            @stats = stats
            @details = details
            @months = months
            @version = self.class.version(organization)
            @blocks = self.class.blocks(organization)
          end

          private

          def block?(key) = @blocks.include?(key)

          def counting_area? = @area && !@only_organization

          def title
            case @version
            when :university then translation(".title_university")
            when :police then translation(".title_police")
            when :bike_shop then translation(".title_bike_shop")
            else
              %w[municipality bike_advocacy].include?(@organization.kind) ? translation(".title_city") : translation(".title")
            end
          end

          def scope_line
            return translation(".scope_organization") unless counting_area?

            if organization_location.present?
              translation(".scope_area_html", distance: number_display(@distance), location: organization_location)
            else
              translation(".scope_area_without_location_html", distance: number_display(@distance))
            end
          end

          def organization_location
            return @organization_location if defined?(@organization_location)

            address_record = @organization.default_address_record
            @organization_location = [address_record&.city, address_record&.region].compact_blank.join(", ")
          end

          def count(key) = @stats[key].count

          def money(amount) = safe_join(["$", number_display(amount)])

          def percent(part, whole) = whole.zero? ? 0 : (part * 100.0 / whole).round

          # Courses have rolled out within the last year, so there's never a prior year to compare
          def course_stat
            ComponentStructs::PriorYearStat.new(count: @details[:course_completions], previous_count: (0 if @compare),
              without_history: true)
          end

          def impact_badge = UI::Badge::Component.new(text: translation(".impact"), color: :purple, icon: "icons/trending-up")

          def impound_set_up? = @organization.enabled?("impound_bikes")

          def tiles
            [registrations_tile,
              (if block?(:motorized)
                 tile(label: translation(".e_vehicles_registered"), value: number_display(count(:motorized)),
                   description: translation(".percent_of_registrations", percent: motorized_percent), stat: @stats[:motorized])
               end),
              tile(label: translation(".e_vehicle_courses"), value: number_display(@details[:course_completions]),
                description: translation(".users_completed_course"), stat: course_stat, impact: true),
              tile(label: translation(".marked_stolen"), value: number_display(count(:stolen)),
                description: translation(".bikes_reported_stolen"), stat: @stats[:stolen]),
              tile(label: translation(".recovered"), value: number_display(count(:recovered)),
                description: translation(".percent_of_stolen", percent: recovered_percent), stat: @stats[:recovered]),
              tile(label: translation(".recovery_value"), value: money(count(:recovery_value)),
                description: translation(".returned_to_owners_html", number: number_display(count(:recovered))),
                stat: @stats[:recovery_value], prefix: "$", impact: true),
              (if block?(:stickers)
                 tile(label: translation(".stickers_assigned"), value: number_display(count(:stickers)),
                   description: translation(".to_registrations_in_period"), stat: @stats[:stickers])
               end),
              (parking_tile if block?(:parking_notifications)),
              (impound_tile if block?(:impounded))].compact
          end

          def tile(label:, value:, description:, stat: nil, prefix: nil, impact: false, muted: false)
            {label:, value:, description:, stat:, prefix:, impact:, muted:}
          end

          def registrations_tile
            label = counting_area? ? translation(".registered_within_html", distance: number_display(@distance)) : translation(".total_registered")
            tile(label:, value: number_display(count(:registrations)), description: translation(".bikes_and_e_vehicles"),
              stat: @stats[:registrations])
          end

          def parking_tile
            resolved = @details[:parking_resolved]
            tile(label: translation(".parking_notifications"), value: number_display(count(:parking_notifications)),
              description: translation(".resolved_by_owner_html", number: number_display(resolved),
                percent: percent(resolved, count(:parking_notifications))),
              stat: @stats[:parking_notifications])
          end

          def impound_tile
            unless impound_set_up?
              return tile(label: translation(".impounded"), value: translation(".not_available"),
                description: translation(".impound_not_set_up"), muted: true)
            end

            tile(label: translation(".impounded"), value: number_display(count(:impounded)),
              description: translation(".claimed_by_owners_html", number: number_display(@details[:impound_claimed])),
              stat: @stats[:impounded])
          end

          def motorized_percent = percent(count(:motorized), count(:registrations))

          def recovered_percent = percent(count(:recovered), count(:stolen))

          def recovery_values = @details[:recovery_values]

          def pos_connected? = @organization.pos? && !@organization.broken_pos?

          def pos = @details[:pos]

          def pos_percent = percent(count(:registered_at_sale), pos[:sold])

          def chart
            prior_year = {name: translation(".prior_year"), data: month_data(:previous_count)}
            this_year = {name: translation(".this_year"), data: month_data(:count)}
            UI::Chart::Component.new(series: @compare ? [prior_year, this_year] : [this_year],
              colors: @compare ? %w[#8ac5ef #016ec2] : %w[#016ec2], height: "280px")
          end

          def month_data(key) = @months.to_h { [I18n.l(it[:month], format: "%b"), it[key]] }

          def busiest_month = @months.max_by { it[:count] }

          def quietest_month = @months.min_by { it[:count] }

          def month_name(month) = I18n.l(month[:month], format: "%B")

          def claimed_percent = percent(@details[:claimed], count(:registrations))

          def staff_rows
            [[translation(".registrations"), count(:registrations), STAFF_MINUTES[:registrations]],
              ([translation(".stickers_assigned"), count(:stickers), STAFF_MINUTES[:stickers]] if block?(:stickers)),
              ([translation(".parking_notifications"), count(:parking_notifications), STAFF_MINUTES[:parking_notifications]] if block?(:parking_notifications)),
              [translation(".stolen_reports"), count(:stolen), STAFF_MINUTES[:stolen]],
              [translation(".exports"), @details[:exports], STAFF_MINUTES[:exports]]].compact
          end

          def top_brands = @details[:top_brands]

          def top_brand_width(brand) = "#{percent(brand[:count], top_brands.first[:count])}%"

          def exports? = @organization.enabled?("csv_exports") || @current_user.superuser?

          def change_location? = @current_user.admin_of?(@organization)
        end
      end
    end
  end
end
