# frozen_string_literal: true

module OrgServices
  # The figures on an organization's dashboard. `bikes` is what the page counts: the
  # organization's own registrations, every registration in its area, or every bike of a verified
  # manufacturer. Stickers, parking, impound, courses, POS sales and top brands are always the
  # organization's own.
  module DashboardCounts
    extend Functionable

    TOP_COUNT = 6
    # A breakdown of fewer bikes than this could point to one owner, so its count isn't shown
    MINIMUM_SHOWN_COUNT = 10
    # A BikebookModel's data is the records of the model and of its market variants. A model whose
    # block hasn't synced has no data, so it matches neither a condition nor its NOT
    BIKEBOOK_E_VEHICLE = "data @? '$.*.motors[*]'"
    BIKEBOOK_CURRENT_COUNTS = {
      current: "TRUE",
      current_e_vehicles: BIKEBOOK_E_VEHICLE,
      without_us_price: "'US' = ANY(markets) AND NOT data @? '$.*.years.* ? (@.original_msrp.type() == \"number\" && " \
        "(!(exists(@.original_msrp_currency)) || @.original_msrp_currency == \"USD\"))'",
      without_geometry: "NOT data @? '$.*.sizes[*].geometry.*'",
      e_vehicles_without_us_class: "'US' = ANY(markets) AND #{BIKEBOOK_E_VEHICLE} AND NOT data @? " \
        "'$.*.motors[*].operating_modes[*].e_vehicle_classifications[*] ? (@ starts with \"evc/us/class-\")'"
    }.freeze

    # blocks: the optional dashboard blocks to count, so a police dashboard skips stickers
    def stats(organization:, bikes:, time_range:, compare:, blocks:)
      previous = compare ? counts(organization:, bikes:, time_range: prior_year(time_range), blocks:) : {}

      counts(organization:, bikes:, time_range:, blocks:).to_h do |key, count|
        [key, ComponentStructs::PriorYearStat.new(count:, previous_count: previous[key])]
      end
    end

    # What only the selected period shows, with no prior-year comparison
    def details(organization:, bikes:, time_range:, blocks:, area:)
      {course_completions: EducationCourseAcknowledgment.acknowledged.for_organization(organization)
        .where(acknowledged_at: time_range).count,
       recovery_values: recovery_values(recoveries(bikes, time_range)),
       # An organization that registers to its own staff first would otherwise read as all claimed
       claimed: (if blocks.include?(:claimed)
                   Ownership.current.claimed.where(bike_id: bikes.where(created_at: time_range).select(:id))
                     .where.not(owner_email: organization.users.select(:email)).count
                 end),
       ever_registered: area ? bikes.count : organization.bikes_ever_registered.count,
       parking_resolved: (organization.parking_notifications.where(created_at: time_range).retrieved.count if blocks.include?(:parking_notifications)),
       impound_claimed: (organization.impound_records.where(created_at: time_range).retrieved_by_owner.count if blocks.include?(:impounded)),
       exports: (Export.where(organization_id: organization.id, created_at: time_range).count if blocks.include?(:staff_time)),
       pos: (pos_details(organization, time_range) if blocks.include?(:registered_at_sale)),
       top_brands: (top_brands(organization, time_range) if blocks.include?(:top_brands)),
       top_models: (top_models(bikes, time_range) if blocks.include?(:top_models)),
       bikebook: (bikebook(organization.manufacturer_id) if blocks.include?(:bikebook)),
       related_organizations: related_organizations(organization, time_range)}
    end

    def months(bikes:, end_time:)
      window = end_time.beginning_of_month - 11.months..end_time
      previous = month_counts(bikes, prior_year(window)).values

      month_counts(bikes, window).map.with_index do |(month, count), index|
        {month:, count:, previous_count: previous[index].to_i}
      end
    end

    def organization_bikes(organization) = Bike.unscoped.current.where(id: organization.bike_organizations.select(:bike_id))

    def prior_year(time_range) = (time_range.first - 1.year)..(time_range.last - 1.year)

    #
    # private below here
    #

    def counts(organization:, bikes:, time_range:, blocks:)
      registered = bikes.where(created_at: time_range)

      {registrations: registered.count,
       motorized: registered.motorized.count,
       stolen: StolenRecord.current_and_not.where(bike_id: bikes.select(:id), created_at: time_range).distinct.count(:bike_id),
       recovered: recoveries(bikes, time_range).distinct.count(:bike_id),
       recovery_value: recovery_values(recoveries(bikes, time_range)).values_at(:owner_value, :average_value).sum,
       stickers: (organization.bike_stickers.where(claimed_at: time_range).count if blocks.include?(:stickers)),
       parking_notifications: (organization.parking_notifications.where(created_at: time_range).count if blocks.include?(:parking_notifications)),
       impounded: (organization.impound_records.where(created_at: time_range).count if blocks.include?(:impounded)),
       registered_at_sale: (registered_at_sale(organization, time_range) if blocks.include?(:registered_at_sale))}.compact
    end

    # Recoveries of the thefts reported in the period, whenever they came, so they never outnumber the thefts
    def recoveries(bikes, time_range)
      StolenRecord.recovered.where(bike_id: bikes.select(:id), created_at: time_range)
    end

    # A recovery the owner didn't value counts at the site-wide average recovery value
    def recovery_values(recoveries)
      owner_values = recoveries.where("estimated_value > 0").pluck(:estimated_value)
      average_count = recoveries.count - owner_values.count

      {owner_count: owner_values.count, owner_value: owner_values.sum,
       average_count:, average_value: average_count * Counts.recovery_average_value}
    end

    def pos_ownerships(organization)
      organization.ownerships.where(pos_kind: Organization.pos_kinds.select { Organization.pos?(it) })
    end

    def registered_at_sale(organization, time_range)
      pos_ownerships(organization).where(created_at: time_range).distinct.count(:bike_id)
    end

    # Ascend sends every bike sold, so a line it couldn't register is a sale without a registration
    def pos_details(organization, time_range)
      unregistered = BulkImport.ascend.where(organization_id: organization.id, created_at: time_range).line_errors_count

      {sold: registered_at_sale(organization, time_range) + unregistered,
       last_sale_at: pos_ownerships(organization).maximum(:created_at)}
    end

    # Never the area's registrations: a shop sees only what it registered itself
    def top_brands(organization, time_range)
      counts = organization_bikes(organization).where(created_at: time_range).group(:manufacturer_id).count.max_by(TOP_COUNT, &:last)
      names = Manufacturer.where(id: counts.map(&:first)).pluck(:id, :name).to_h

      counts.map { |manufacturer_id, count| {name: names[manufacturer_id], count:} }
    end

    # Only bikes registered as a Bike Book model
    def top_models(bikes, time_range)
      counts = bikes.where(created_at: time_range).joins(:vehicle_specification)
        .where.not(vehicle_specifications: {bikebook_model_id: nil})
        .group("vehicle_specifications.bikebook_model_id").count.max_by(TOP_COUNT, &:last)
      models = BikebookModel.with_deleted.where(id: counts.map(&:first)).index_by(&:id)

      counts.map { |id, count| {model: models[id], count: (count if count >= MINIMUM_SHOWN_COUNT)} }
    end

    # The manufacturer's models, and the gaps in those sold in the years around now
    def bikebook(manufacturer_id)
      models = BikebookModel.where(manufacturer_id:)
      years = (Time.current.year - 1)..(Time.current.year + 1)
      count, first_year, final_year = models.pick(Arel.sql("COUNT(*)"), Arel.sql("MIN(first_year)"),
        Arel.sql("MAX(COALESCE(final_year, first_year))"))
      current = models.where(first_year: ..years.last, final_year: [nil, years.first..])
        .pick(*BIKEBOOK_CURRENT_COUNTS.values.map { Arel.sql("COUNT(*) FILTER (WHERE #{it})") })

      {count:, first_year:, final_year:, years:, **BIKEBOOK_CURRENT_COUNTS.keys.zip(current).to_h}
    end

    def related_organizations(organization, time_range)
      organizations = organization.child_organizations.reorder(:name).to_a +
        organization.nearby_organizations.reorder(:name).to_a
      return [] if organizations.empty?

      counts = Bike.unscoped.current.where(created_at: time_range).joins(:bike_organizations)
        .where(bike_organizations: {organization_id: organizations.map(&:id)})
        .group("bike_organizations.organization_id").count

      organizations.map { |related| {organization: related, child: related.parent_organization_id == organization.id, count: counts[related.id].to_i} }
    end

    def month_counts(bikes, window)
      bikes.group_by_month(:created_at, range: window).count
    end

    conceal :counts, :recoveries, :recovery_values, :pos_ownerships, :registered_at_sale, :pos_details,
      :top_brands, :top_models, :bikebook, :related_organizations, :month_counts
  end
end
