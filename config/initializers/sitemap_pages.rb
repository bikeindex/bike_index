# This is a class so that we can test that we're including the relevant routes
class SitemapPages
  INFORMATION = %w[about ambassadors_current ambassadors_how_to
    bike_shop_packages for_bike_shops for_community_groups for_cities for_law_enforcement
    for_schools help donate protect_your_bike serials where resources
    privacy terms vendor_terms security how_not_to_buy_stolen lightspeed
    ascend membership].freeze

  ADDITIONAL = %w[organizations/new documentation/api_v3 recovery_stories
    strava_search manufacturers search/registrations search/marketplace stolen
    marketplace/how-it-works ascend/setup theft-rings bikebook_schemas shop].freeze
end
