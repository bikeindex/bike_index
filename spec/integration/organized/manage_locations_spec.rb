# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Organized manage locations", :js, type: :system do
  let(:organization) do
    FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs: %w[impound_bikes], show_on_map: false)
  end
  let(:user) { FactoryBot.create(:organization_admin, organization:) }
  let!(:location) { FactoryBot.create(:location, :with_address_record, organization:, name: "First spot") }

  before do
    sign_in(user)
  end

  it "adds a location, and shows the options that apply" do
    visit "/o/#{organization.to_param}/manage/locations"

    # the last location can't be removed, and an org off the map has nothing to make visible
    expect(page).to have_no_button("Remove location")
    expect(page).to have_no_field("Publicly visible")

    check "Display #{organization.name} on Bike Index partner map"
    expect(page).to have_field("Publicly visible")

    click_button "Add location"
    expect(page).to have_button("Remove location", count: 2)

    within(all(".nested-fields-wrapper").last) do
      fill_in "Location name", with: "Second spot"
      fill_in "City", with: "Portland"
      check "Impound location"
    end
    # one impound location is the default by itself
    expect(page).to have_no_field("Default impound location")

    within(all(".nested-fields-wrapper").first) { check "Impound location" }
    within(all(".nested-fields-wrapper").last) { check "Default impound location" }
    within(all(".nested-fields-wrapper").first) do
      expect(page).to have_field("Default impound location", checked: false)
    end

    click_button "Save"
    expect(page).to have_content("updated successfully")

    expect(organization.reload.show_on_map).to be true
    expect(organization.locations.pluck(:name, :impound_location, :default_impound_location))
      .to match_array([["First spot", true, false], ["Second spot", true, true]])
    expect(organization.locations.find_by(name: "Second spot").address_record.city).to eq "Portland"
  end
end
