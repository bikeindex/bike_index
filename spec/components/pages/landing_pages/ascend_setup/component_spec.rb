# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pages::LandingPages::AscendSetup::Component, type: :component do
  let(:component) { render_inline(described_class.new) }

  it "walks through the setup with a copyable query" do
    expect(component).to have_css("section#steps > ol > li", count: 3)
    expect(component).to have_link("Start setup", href: "#steps")
    expect(component).to have_link("create a shop account", href: "/organizations/new")
    expect(component).to have_link("bikeshops@bikeindex.org", href: "mailto:bikeshops@bikeindex.org?subject=Password%20for%20POS%20bicycle%20registration")
    expect(component).to have_link("How to Run a Custom Query", href: described_class::RUN_A_QUERY_URL, count: 2)
    expect(component).to have_button("Copy query")
    expect(component.at_css("button[data-controller='ui--copy-button']")["data-ui--copy-button-text-value"]).to eq described_class::SALES_FEED_QUERY
    expect(component).to have_css("pre code", text: "AND S.ID NOT IN (SELECT SalesID FROM Idx)")
    expect(component).to have_text("ascendftp.bikeindex.org:20")
    expect(component).to have_css("section#opt-out", text: "NO BIKE INDEX")
    expect(component).to have_link("Ascend integration overview", href: "/ascend")
  end
end
