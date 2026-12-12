# frozen_string_literal: true

module Pages
  module Org
    module Dashboard
      module Index
        # One page in five versions, picked by the organization's kind, or :manufacturer for a verified
        # brand, which counts every bike of its manufacturer. Registrations, theft and recovery, and the
        # month chart are on every version; BLOCKS adds the rest
        class Component < ApplicationComponent
          # Template Dependency: UI::Chart::Component
          FORM_ID = "dashboard_filters"
          LABEL_CLASSES = "tw:text-[13px] tw:font-bold tw:tracking-[0.06em] tw:text-gray-600 tw:uppercase tw:dark:text-gray-400"

          BLOCKS = {
            university: %i[motorized claimed stickers parking_notifications impounded staff_time climate],
            police: %i[claimed impounded],
            city: %i[motorized claimed climate],
            bike_shop: %i[motorized claimed registered_at_sale top_brands],
            manufacturer: %i[motorized bikebook top_models]
          }.freeze

          STAFF_MINUTES = {registrations: 4, stickers: 1, parking_notifications: 6, stolen: 15, exports: 30}.freeze
          # EPA figures for a typical passenger car
          CO2_KG_PER_CAR_MILE = 0.4
          CO2_TONS_PER_CAR_YEAR = 4.6
          CLIMATE_MILES_PER_BIKE = 500
          CLIMATE_CAR_TRIP_SHARE = 50

          class << self
            def version(organization)
              # A verified brand, counted across every bike of its manufacturer
              return :manufacturer if manufacturer?(organization)

              case organization.kind
              when "school" then :university
              when "law_enforcement" then :police
              when "bike_shop" then :bike_shop
              else :city
              end
            end

            def blocks(organization) = BLOCKS.fetch(version(organization))

            def manufacturer?(organization) = organization.official_manufacturer? && organization.manufacturer_id.present?

            # A university always sees its own registrations; the area is what regional_bike_counts pays for
            def area?(organization)
              !%i[university manufacturer].include?(version(organization)) && organization.regional? && organization.search_coordinates_set?
            end

            def permitted_distance(distance, organization)
              GeocodeHelper.permitted_distance(distance, default_distance: organization.search_radius_miles.round)
            end

            # compare is the preference, kept through the all-time period, which has no year before it
            def comparing?(compare, period) = compare && period != "all"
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

          # Courses are about the organization's own users, which a brand-wide count isn't
          def brand_wide? = @version == :manufacturer

          def counting_area? = @area && !@only_organization

          def comparing? = self.class.comparing?(@compare, @period)

          def comparing_disabled? = @period == "all"

          def title
            case @version
            when :university then translation(".title_university")
            when :police then translation(".title_police")
            when :bike_shop then translation(".title_bike_shop")
            when :manufacturer then translation(".title_manufacturer")
            else
              %w[municipality bike_advocacy].include?(@organization.kind) ? translation(".title_city") : translation(".title")
            end
          end

          def scope_line
            return translation(".scope_manufacturer", manufacturer: manufacturer_name) if brand_wide?
            return translation(".scope_organization") unless counting_area?

            if organization_location.present?
              translation(".scope_area_html", distance: number_display(@distance), location: organization_location)
            else
              translation(".scope_area_without_location_html", distance: number_display(@distance))
            end
          end

          def ever_registered_label
            if brand_wide?
              translation(".ever_registered_manufacturer", manufacturer: manufacturer_name)
            elsif counting_area?
              translation(".ever_registered_in_area")
            else
              translation(".ever_registered")
            end
          end

          def organization_location
            return @organization_location if defined?(@organization_location)

            @organization_location = @organization.default_address_record
              &.formatted_address_string(visible_attribute: :city, render_country: false)
          end

          def count(key) = @stats[key].count

          def money(amount) = safe_join(["$", number_display(amount)])

          def percent(part, whole) = whole.zero? ? 0 : (part * 100.0 / whole).round

          # Courses have rolled out within the last year, so there's never a prior year to compare
          def course_stat
            ComponentStructs::PriorYearStat.new(count: @details[:course_completions], previous_count: (0 if comparing?),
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
              (unless brand_wide?
                 tile(label: translation(".e_vehicle_courses"), value: number_display(@details[:course_completions]),
                   description: translation(".users_completed_course_count", count: @details[:course_completions]),
                   stat: course_stat, impact: true)
               end),
              tile(label: translation(".marked_stolen"), value: number_display(count(:stolen)),
                description: translation(".bikes_reported_stolen_count", count: count(:stolen)), stat: @stats[:stolen]),
              tile(label: translation(".recovered"), value: number_display(count(:recovered)),
                description: translation(".percent_of_stolen", percent: recovered_percent), stat: @stats[:recovered]),
              tile(label: translation(".recovery_value"), value: money(count(:recovery_value)),
                description: translation(".returned_to_owners_count_html", number: number_display(count(:recovered)),
                  count: count(:recovered)),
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
            tile(label:, value: number_display(count(:registrations)),
              description: translation(".bikes_and_e_vehicles_count", count: count(:registrations)),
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
            UI::Chart::Component.new(series: comparing? ? [prior_year, this_year] : [this_year],
              colors: comparing? ? %w[#8ac5ef #016ec2] : %w[#016ec2], height: "280px")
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

          def related_organizations = @details[:related_organizations]

          def related_organization_label(related)
            organization = related[:organization]
            if !related[:child]
              safe_join([organization.name, tag.span(translation(".nearby"), class: "tw:text-gray-600 tw:dark:text-gray-400")], " ")
            elsif @current_user.member_of?(organization)
              link_to(organization.name, organization_dashboard_index_path(organization_id: organization.to_param), class: "twlink")
            else
              organization.name
            end
          end

          def top_brands = @details[:top_brands]

          def manufacturer_name = @organization.manufacturer.name

          def top_models = @details[:top_models].map { {name: it[:model].name, detail: model_years(it[:model]), count: it[:count]} }

          def model_years(model) = year_range(model.first_year, model.final_year || translation(".current"))

          def year_range(first, last) = (first == last) ? first.to_s : "#{first}–#{last}"

          def bikebook = @details[:bikebook]

          def bikebook_years = year_range(bikebook[:years].first, bikebook[:years].last)

          def bikebook_gaps
            {translation(".without_us_price") => bikebook[:without_us_price],
             translation(".without_geometry") => bikebook[:without_geometry],
             translation(".e_bikes_without_us_class") => bikebook[:e_vehicles_without_us_class]}
          end

          # Any market, as Bike Book otherwise narrows to the visitor's, which the card's counts aren't
          def bikebook_filters
            {manufacturer: @organization.manufacturer.slug, year_min: bikebook[:years].first, year_max: bikebook[:years].last,
             market_scope: "any"}
          end

          def explore_bikebook_path = bikebook_path(bikebook_filters)

          def bikebook_correction_path = bikebook_path(**bikebook_filters, "modal_#{Pages::Bikebook::Correction::Component::MODAL_ID}": 1)

          def exports? = @organization.enabled?("csv_exports")

          def change_location? = @current_user.admin_of?(@organization)
        end
      end
    end
  end
end
