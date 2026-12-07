# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Organized parking notifications", :js, type: :system do
  let(:organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: %w[parking_notifications impound_bikes]) }
  let(:user) { FactoryBot.create(:organization_admin, organization:) }
  let(:base_url) { "/o/#{organization.to_param}/parking_notifications" }
  let(:bike) { FactoryBot.create(:bike_organized, creation_organization: organization) }

  let!(:unregistered) { FactoryBot.create(:parking_notification_unregistered, organization:, user:) }
  let!(:abandoned) { FactoryBot.create(:parking_notification_organized, organization:, user:, kind: "appears_abandoned_notification") }
  let!(:retrieved) { FactoryBot.create(:parking_notification_organized, :retrieved, organization:, user:) }

  before do
    # The bike show page renders in a readonly (reading-role) connection, so
    # pre-create the static gear records it builds lazily — otherwise the first
    # render attempts a write and raises ActiveRecord::ReadOnlyError.
    RearGearType.fixed
    FrontGearType.fixed
    # Below the sidebar's 760px breakpoint, where it's an overlay behind the top
    # bar's hamburgler. Chrome's --window-size flag is unreliable in headless
    # mode, so resize explicitly.
    page.current_window.resize_to(720, 2000)
    sign_in(user)
  end

  # Serves an empty MapLibre style so the map builds without fetching basemap tiles
  def locate_device(latitude, longitude)
    page.driver.with_playwright_page(&:context).tap do |browser_context|
      browser_context.grant_permissions(["geolocation"])
      browser_context.set_geolocation({latitude:, longitude:, accuracy: 20})
      browser_context.route("https://maps.bikeindex.org/**", proc { |route, _request|
        route.fulfill(status: 200, json: {version: 8, sources: {}, layers: []})
      })
    end
  end

  # Each filter loads a new page, and a click before ui--dropdown connects doesn't open it
  def click_filter(menu, text)
    wait_for_stimulus("ui--dropdown")
    click_button "Open #{menu} menu"
    click_link text
  end

  # Turbo Drive is off, so the click itself waits out the POST and its redirected page
  def submit_notification = using_wait_time(10) { click_button "Create parking notification" }

  def row_for(notification) = "tr:has(> td > a[href$='/parking_notifications/#{notification.id}'])"

  # The rows the map controller tracks - which excludes the popup's clone, stripped of its map cell
  let(:rows) { "tr:has([data-org--parking-notifications-index-target='mapButton'])" }

  it "creates a parking notification through the redesigned registration show page" do
    # The redesign is desktop-first; the mobile resize above is only for the
    # sidebar-as-overlay path the other example needs.
    page.current_window.resize_to(1400, 2000)
    visit registration_path(bike)

    # Open the parking-notification card in the org-admin action panel. The org
    # also has impound enabled, so scope to the notification trigger by its label.
    within("main") { click_button "Parking Notification" }

    # Skip the geolocation prompt by entering the address by hand; this reveals the
    # address fields and enables the (initially disabled) submit button.
    choose "Enter address manually", allow_label_click: true
    fill_in "parking_notification_street", with: "100 Main St"
    fill_in "parking_notification_city", with: "New York"
    choose "Parked incorrectly", allow_label_click: true

    expect {
      submit_notification
      expect(page).to have_content("Parking Notification for #{bike.type} created", wait: 10)
    }.to change(bike.parking_notifications, :count).by(1)

    notification = bike.reload.parking_notifications.last
    expect(notification.kind).to eq "parked_incorrectly_notification"
    expect(notification.organization).to eq organization
    expect(notification.user).to eq user
  end

  context "with an unregistered vehicle" do
    let!(:surly) { FactoryBot.create(:manufacturer, name: "Surly") }
    let!(:black) { Color.black }

    before do
      Autocomplete::Loader.clear_redis
      Autocomplete::Loader.load_all(%w[Manufacturer])
    end

    def latitude_field(latitude)
      have_field("parking_notification[latitude]", type: :hidden, with: latitude.to_s, wait: 15)
    end

    it "registers it along with the notification, serial optional, and locates the next one afresh" do
      page.current_window.resize_to(1400, 2000)
      browser_context = locate_device(37.759681, -122.4275348)
      visit base_url
      click_link "New notification for unregistered bike"
      expect(page).to have_link "Registration form settings"
      expect(page).to latitude_field(37.759681)
      # Where the officer has walked to by the next vehicle
      browser_context.set_geolocation({latitude: 37.77, longitude: -122.45, accuracy: 20})

      type_into("#bike_manufacturer_id", "Surly")
      click_combobox_option("Surly")
      type_into("#bike_primary_frame_color_id", "Black")
      click_combobox_option("Black")
      fill_in "bike[frame_model]", with: "Cross-Check"

      choose "Enter address manually", allow_label_click: true
      fill_in "parking_notification_street", with: "100 Main St"
      fill_in "parking_notification_city", with: "New York"
      choose "Parked incorrectly", allow_label_click: true
      fill_in "parking_notification[internal_notes]", with: "Locked to the rail"

      expect {
        submit_notification
        expect(page).to have_content("Parking notification created for bike", wait: 10)
      }.to change(Bike.unscoped, :count).by(1)

      bike = Bike.unscoped.reorder(:id).last
      expect(bike).to have_attributes(status: "unregistered_parking_notification", serial_number: "unknown",
        manufacturer: surly, frame_model: "Cross-Check", primary_frame_color: black, creation_organization: organization)
      expect(bike.parking_notifications.last).to have_attributes(kind: "parked_incorrectly_notification",
        internal_notes: "Locked to the rail", organization:, user:)

      expect(page).to latitude_field(37.77)
    end
  end

  # A pin in the middle of a park has no address of its own, so the reverse geocode
  # answers with somewhere else entirely (the suite-wide New York stub). The pin is
  # the location; the geocoded address only describes it, and must not move it.
  context "with the pin somewhere that has no address" do
    # Middle of Golden Gate Park
    let(:latitude) { 37.759681 }
    let(:longitude) { -122.4275348 }

    def coordinate(field)
      find("input[name='parking_notification[#{field}]']", visible: false).value.to_f
    end

    it "creates the notification at the pin, not at the geocoded address" do
      page.current_window.resize_to(1400, 2000)
      locate_device(latitude, longitude)
      visit registration_path(bike)

      # Opening the panel geolocates, which stamps the hidden coordinate fields and
      # enables the (initially disabled) submit button
      within("main") { click_button "Parking Notification" }
      choose "Parked incorrectly", allow_label_click: true

      expect(page).to have_button("Create parking notification", disabled: false, wait: 15)
      expect(coordinate("latitude")).to be_within(0.000001).of(latitude)
      expect(coordinate("longitude")).to be_within(0.000001).of(longitude)

      expect {
        submit_notification
        expect(page).to have_content("Parking Notification for #{bike.type} created", wait: 10)
      }.to change(bike.parking_notifications, :count).by(1)

      notification = bike.reload.parking_notifications.last
      expect(notification.latitude).to be_within(0.000001).of(latitude)
      expect(notification.longitude).to be_within(0.000001).of(longitude)
      # The geocode ran and described a different place — its address is kept, its
      # coordinates are discarded
      expect(notification.street).to eq "278 Broadway"
      expect(notification.city).to eq "New York"
    end
  end

  it "creates a parking notification on the bike show page, then filters them through the dropdown menus" do
    # Create a parking notification through the bike show interface. Regression:
    # the "New parking notification" button must open the form (it was wired to
    # Bootstrap's collapse plugin, which is no longer loaded).
    # The example above covers the same flow on the redesigned page
    visit bike_path(bike)
    wait_for_stimulus("ui--dropdown")
    click_button "Open #{organization.short_name} menu"
    click_button "View in Legacy Viewer"
    expect(page).to have_css(".organized-access-panel")
    wait_for_page_script
    click_on "New parking notification"
    choose "Parked incorrectly"

    # The form requests the device location, which fills the hidden coordinate
    # fields and enables the (initially disabled) submit button. If the location
    # is unavailable it falls back to manual address entry — fill it in so the
    # notification is valid either way.
    expect(page).to have_button("Create parking notification!", disabled: false, wait: 15)
    if page.has_field?("parking_notification_street", visible: true, wait: 0)
      fill_in "parking_notification_street", with: "100 Main St"
      fill_in "parking_notification_city", with: "New York"
    end
    click_on "Create parking notification!"
    expect(page).to have_content("Parking Notification for #{bike.type} created", wait: 10)

    registered = bike.reload.parking_notifications.first
    expect(registered.kind).to eq "parked_incorrectly_notification"

    dismiss_flash_messages

    open_org_sidebar
    within("#org_sidebar_nav") do
      click_button "Parking Notifications"
      click_link "Search Parking Notifications"
    end
    expect(page).to have_current_path(/\A#{Regexp.escape(base_url)}(\?|\z)/, wait: 10)

    # Default view (status=current) lists the three current notifications
    expect(page).to have_css(row_for(registered), wait: 20)
    expect(page).to have_css(row_for(unregistered))
    expect(page).to have_css(row_for(abandoned))
    expect(page).to have_css(rows, count: 3)

    click_filter("All bikes", "Registered bikes only")
    expect(page).to have_css(row_for(registered), wait: 20)
    expect(page).to have_css(row_for(abandoned))
    expect(page).not_to have_css(row_for(unregistered))
    expect(page).to have_css(rows, count: 2)

    # Clicking the active item toggles it off — unregistered comes back.
    click_filter("Registered bikes only", "Registered bikes only")
    expect(page).to have_css(row_for(unregistered), wait: 20)
    expect(page).to have_css(rows, count: 3)

    # "Only unregistered bikes" hides the registered ones.
    click_filter("All bikes", "Only unregistered bikes")
    expect(page).to have_css(row_for(unregistered), wait: 20)
    expect(page).not_to have_css(row_for(registered))
    expect(page).not_to have_css(row_for(abandoned))
    expect(page).to have_css(rows, count: 1)

    # "All bikes" shows everything again.
    click_filter("Only unregistered bikes", "All bikes")
    expect(page).to have_css(rows, count: 3, wait: 20)

    # Status dropdown: "Resolved" shows the retrieved notification.
    click_filter("Current notifications", "Resolved notifications")
    expect(page).to have_css(row_for(retrieved), wait: 20)
    expect(page).not_to have_css(row_for(registered))
    expect(page).to have_css(rows, count: 1)

    # Toggle the active status off — back to the three current notifications.
    click_filter("Resolved notifications", "Resolved notifications")
    expect(page).to have_css(row_for(registered), wait: 20)
    expect(page).to have_css(rows, count: 3)
    expect(page).not_to have_css(row_for(retrieved))

    # Kind dropdown narrows to a single kind.
    click_filter("All types", "Appears abandoned notifications")
    expect(page).to have_css(row_for(abandoned), wait: 20)
    expect(page).not_to have_css(row_for(registered))
    expect(page).to have_css(rows, count: 1)
  end

  it "maps the notifications, and resolves only the checked ones in view" do
    # In Chicago, while the others are at the geocoder stub's New York
    far_away = FactoryBot.create(:parking_notification_organized, organization:, user:, latitude: 41.8781, longitude: -87.6298)
    # As when the geocoder fails: the address alone passes validation
    ungeocoded = FactoryBot.create(:parking_notification_organized, organization:, user:, latitude: nil, longitude: nil, skip_geocoding: true, street: "1 Main St")
    page.current_window.resize_to(1400, 2000)
    page.driver.with_playwright_page do |playwright_page|
      # Serve an empty MapLibre style so the map builds without fetching basemap tiles
      playwright_page.context.route("https://maps.bikeindex.org/**", proc { |route, _request|
        route.fulfill(status: 200, json: {version: 8, sources: {}, layers: []})
      })
      # MapLibre jumps rather than flies, skipping the seconds-long New York to Chicago flight
      playwright_page.emulate_media(reducedMotion: "reduce")
    end
    # An area around both New York and Chicago
    visit "#{base_url}?search_southwest_coords=40,-88&search_northeast_coords=42.5,-73"
    expect(page).to have_link("search everywhere")

    # Every current notification gets a pin, and the map fits to them all
    expect(page).to have_css(".maplibregl-marker", count: 3, wait: 15)
    expect(page).to have_css(rows, count: 3)
    expect(page).to have_content("3 visible")

    within(row_for(abandoned)) { click_button "Show on map" }
    within(".maplibregl-popup") do
      expect(page).to have_content("Appears abandoned")
      expect(page).not_to have_link("Created")
    end
    expect(page).to have_css(".maplibregl-marker[aria-current='true']", count: 1)
    find("body").send_keys(:escape)
    expect(page).not_to have_css(".maplibregl-popup")
    expect(page).not_to have_css(".maplibregl-marker[aria-current]")

    fill_in "Search map", with: "New York"
    find_field("Search map").send_keys(:enter)
    expect(page).to have_content("2 visible", wait: 15)
    # A place search drops the searched area
    expect(page).not_to have_link("search everywhere")
    expect(page).to have_css(row_for(far_away), visible: :hidden)

    click_button "retrieve/send repeat notification"
    click_button "Select all"
    expect(page).to have_current_path(/[?&]checked=all\b/)

    # The selection, and the column showing it, survive a reload
    visit page.current_url
    expect(page).to have_content("2 visible", wait: 15)
    expect(page).to have_no_button("retrieve/send repeat notification")
    expect(all("input[data-table-multi-checkbox-target='checkbox']", visible: :all).map(&:checked?)).to eq [true] * 4
    select "Mark retrieved/resolved", from: "kind"
    expect {
      click_button "Resolve notifications"
      expect(page).to have_css(rows, count: 2, visible: :all, wait: 10)
    }.to change { [unregistered, abandoned].map { it.reload.status } }.to(%w[retrieved retrieved])
    expect([far_away, ungeocoded].map { it.reload.status }).to eq %w[current current]

    # Back on the searched place, with only the far away notification left. Fitting to it
    # leaves the place, so the URL stops reopening there
    expect(page).to have_current_path(/map_location=New/)
    # The resolve reloads the page, and the map waits on MapLibre from the CDN again
    expect(page).to have_content("0 visible", wait: 15)
    click_button "Fit map to notifications"
    # The count updates when the map lands on Chicago
    expect(page).to have_content("1 visible")
    expect(page).not_to have_current_path(/map_location/)
    # The ungeocoded row has no pin to bring into view
    expect(page).not_to have_button("Fit map to notifications")

    find("#{row_for(far_away)} a[href$='/parking_notifications/#{far_away.id}']").click
    wait_for_stimulus("org--parking-notification-repeat")
    select "Mark retrieved/resolved", from: "kind"
    expect(page).to have_button("Resolve notification")
    click_button "Resolve notification"
    expect(page).to have_no_button("Resolve notification")
    expect(far_away.reload.status).to eq "retrieved"
  end
end
