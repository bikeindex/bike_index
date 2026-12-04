# frozen_string_literal: true

module OrgServices
  # The figures on an organization's dashboard. `bikes` is what the page counts: the
  # organization's own registrations, or every registration in its area. Stickers, parking,
  # impound, courses, POS sales and top brands are always the organization's own.
  module DashboardCounts
    extend Functionable

    TOP_BRANDS_COUNT = 6

    # blocks: the optional dashboard blocks to count, so a police dashboard skips stickers
    def stats(organization:, bikes:, time_range:, compare:, blocks:)
      previous = compare ? counts(organization:, bikes:, time_range: prior_year(time_range), blocks:) : {}

      counts(organization:, bikes:, time_range:, blocks:).to_h do |key, count|
        [key, ComponentStructs::PriorYearStat.new(count:, previous_count: previous[key])]
      end
    end

    # What only the selected period shows, with no prior-year comparison
    def details(organization:, bikes:, time_range:, blocks:, area:)
      registered = bikes.where(created_at: time_range)

      {course_completions: EducationCourseAcknowledgment.acknowledged.for_organization(organization)
        .where(acknowledged_at: time_range).count,
       recovery_values: recovery_values(recoveries(bikes, time_range)),
       claimed: Ownership.current.claimed.where(bike_id: registered.select(:id)).count,
       ever_registered: area ? bikes.count : organization.bikes_ever_registered.count,
       parking_resolved: (organization.parking_notifications.where(created_at: time_range).retrieved.count if blocks.include?(:parking_notifications)),
       impound_claimed: (organization.impound_records.where(created_at: time_range).retrieved_by_owner.count if blocks.include?(:impounded)),
       exports: (Export.where(organization_id: organization.id, created_at: time_range).count if blocks.include?(:staff_time)),
       pos: (pos_details(organization, time_range) if blocks.include?(:registered_at_sale)),
       top_brands: (top_brands(organization, time_range) if blocks.include?(:top_brands))}
    end

    # The twelve months ending with the period, each beside the same month a year earlier
    def months(bikes:, end_time:)
      window = end_time.beginning_of_month - 11.months..end_time
      previous = month_counts(bikes, prior_year(window)).values

      month_counts(bikes, window).map.with_index do |(month, count), index|
        {month:, count:, previous_count: previous[index].to_i}
      end
    end

    def prior_year(time_range) = (time_range.first - 1.year)..(time_range.last - 1.year)

    #
    # private below here
    #

    def counts(organization:, bikes:, time_range:, blocks:)
      registered = bikes.where(created_at: time_range)

      {registrations: registered.count,
       motorized: registered.motorized.count,
       stolen: StolenRecord.unscoped.where(bike_id: bikes.select(:id), created_at: time_range).count,
       recovered: recoveries(bikes, time_range).count,
       recovery_value: recovery_values(recoveries(bikes, time_range)).values_at(:owner_value, :average_value).sum,
       stickers: (organization.bike_stickers.where(claimed_at: time_range).count if blocks.include?(:stickers)),
       parking_notifications: (organization.parking_notifications.where(created_at: time_range).count if blocks.include?(:parking_notifications)),
       impounded: (organization.impound_records.where(created_at: time_range).count if blocks.include?(:impounded)),
       registered_at_sale: (registered_at_sale(organization, time_range) if blocks.include?(:registered_at_sale))}.compact
    end

    def recoveries(bikes, time_range)
      StolenRecord.recovered.where(bike_id: bikes.select(:id), recovered_at: time_range)
    end

    # A recovery the owner didn't value counts at the site-wide average recovery value
    def recovery_values(recoveries)
      owner_values = recoveries.where("estimated_value > 0").pluck(:estimated_value)
      average_count = recoveries.count - owner_values.count

      {owner_count: owner_values.count, owner_value: owner_values.sum,
       average_count:, average_value: average_count * Counts.recovery_average_value}
    end

    def pos_ownerships(organization)
      Ownership.where(organization_id: organization.id, pos_kind: Organization.pos_kinds.select { Organization.pos?(it) })
    end

    def registered_at_sale(organization, time_range)
      pos_ownerships(organization).where(created_at: time_range).distinct.count(:bike_id)
    end

    # Ascend sends every bike sold, so a line it couldn't register is a sale without a registration
    def pos_details(organization, time_range)
      unregistered = BulkImport.ascend.where(organization_id: organization.id, created_at: time_range)
        .sum { it.line_errors.to_a.size }

      {sold: registered_at_sale(organization, time_range) + unregistered,
       last_sale_at: pos_ownerships(organization).maximum(:created_at)}
    end

    # Never the area's registrations: a shop sees only what it registered itself
    def top_brands(organization, time_range)
      counts = Bike.unscoped.current.where(id: organization.bike_organizations.select(:bike_id), created_at: time_range)
        .group(:manufacturer_id).count.max_by(TOP_BRANDS_COUNT, &:last)
      names = Manufacturer.where(id: counts.map(&:first)).pluck(:id, :name).to_h

      counts.map { |manufacturer_id, count| {name: names[manufacturer_id], count:} }
    end

    def month_counts(bikes, window)
      bikes.group_by_month(:created_at, range: window).count
    end

    conceal :counts, :recoveries, :recovery_values, :pos_ownerships, :registered_at_sale, :pos_details,
      :top_brands, :month_counts
  end
end
