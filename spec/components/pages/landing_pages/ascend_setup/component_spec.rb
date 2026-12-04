# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pages::LandingPages::AscendSetup::Component, type: :component do
  let(:component) { render_inline(described_class.new(**options)) }
  let(:options) { {} }

  it "copies the same query it shows" do
    expect(component).to have_css("section#steps > ol > li", count: 3)
    copy_button = component.at_css("button[data-controller='ui--copy-button']")
    expect(copy_button["data-ui--copy-button-text-value"]).to eq described_class::SALES_FEED_QUERY
    expect(component.at_css("pre code").text).to eq described_class::SALES_FEED_QUERY
    expect(described_class::SALES_FEED_QUERY).to include("P.[Store UPC]='NO BIKE INDEX'")
    expect(component).to have_link("bikeshops@bikeindex.org", href: "mailto:bikeshops@bikeindex.org?subject=Password%20for%20Ascend")
    expect(component).to have_link("create a shop account", href: "/organizations/new")
    expect(component).to_not have_text("Your shop is on Bike Index")
  end

  context "with a shop" do
    let(:options) { {has_shop: true} }

    it "marks the account done" do
      expect(component).to have_text("Your shop is on Bike Index")
      expect(component).to_not have_link("create a shop account")
    end
  end
end
