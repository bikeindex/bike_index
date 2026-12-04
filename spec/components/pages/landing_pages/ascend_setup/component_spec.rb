# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pages::LandingPages::AscendSetup::Component, type: :component do
  let(:component) { render_inline(described_class.new) }

  it "copies the same query it shows" do
    expect(component).to have_css("section#steps > ol > li", count: 3)
    copy_button = component.at_css("button[data-controller='ui--copy-button']")
    expect(copy_button["data-ui--copy-button-text-value"]).to eq described_class::SALES_FEED_QUERY
    expect(component.at_css("pre code").text).to eq described_class::SALES_FEED_QUERY
    expect(described_class::SALES_FEED_QUERY).to include("P.[Store UPC]='NO BIKE INDEX'")
    expect(component).to have_link("bikeshops@bikeindex.org", href: "mailto:bikeshops@bikeindex.org?subject=Password%20for%20POS%20bicycle%20registration")
  end
end
