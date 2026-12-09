# frozen_string_literal: true

module SearchRadiusMetricable
  extend ActiveSupport::Concern

  DEFAULT_RADIUS_MILES = 50

  included do
    before_validation :set_search_radius
  end

  def bounding_box(distance = search_radius_miles)
    GeocodeHelper.bounding_box(search_coordinates, distance)
  end

  # The box narrows by index; its corners reach past the radius, so the distance trims them
  def within_distance(scope, distance = search_radius_miles)
    distance_sql = Geocoder::Sql.full_distance(*search_coordinates, "#{scope.table_name}.latitude",
      "#{scope.table_name}.longitude", units: :mi)

    scope.within_bounding_box(bounding_box(distance)).where("#{distance_sql} <= ?", distance)
  end

  def search_radius_metric_units?
    @search_radius_metric_units ||= metric_units? # assign because through multiple tables
  end

  def default_search_radius_miles
    search_rad = organization&.search_radius_miles if self.class != Organization
    search_rad || DEFAULT_RADIUS_MILES
  end

  def search_radius_kilometers
    UnitSystem.miles_to_kilometers(search_radius_miles).to_i
  end

  def search_radius_kilometers=(val)
    self.search_radius_miles = UnitSystem.kilometers_to_miles(val) if val.present?
  end

  def search_radius_display
    if search_radius_metric_units?
      "#{search_radius_kilometers} km"
    else
      "#{search_radius_miles.to_i} miles"
    end
  end

  def set_search_radius
    if search_radius_miles.blank? || search_radius_miles < 1
      self.search_radius_miles = default_search_radius_miles
      # switch km default to 100
      self.search_radius_kilometers = 100 if search_radius_metric_units? && search_radius_miles == default_search_radius_miles
    end
  end
end
