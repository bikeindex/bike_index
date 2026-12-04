# frozen_string_literal: true

require "rails_helper"

RSpec.describe SharedBlocks::MainContent::OrganizedDonationAsk::Component, type: :component do
  let(:organization) { FactoryBot.create(:organization, kind: "bike_shop") }
  let(:cookies) { {} }
  let(:component) do
    cookies.each { |name, value| vc_test_controller.request.cookies[name] = value }
    render_inline(described_class.new(current_organization: organization))
  end

  it "renders the ask with both donate links" do
    expect(component).to have_css "h2", text: "Bike Index has always been free."
    expect(component).to have_css "strong", text: "$10 a month, or $120 a year"
    expect(component).to have_link "Donate $120", href: "http://test.host/donate?initial_amount=120&source=shop-dashboard"
    expect(component).to have_link "Give a different amount", href: "http://test.host/donate?source=shop-dashboard"
    expect(component).to have_button "Hide for 30 days"
  end

  context "when the organization isn't a bike shop" do
    let(:organization) { FactoryBot.create(:organization, kind: "law_enforcement") }

    it "does not render" do
      expect(component.to_html).to be_blank
    end
  end

  context "when dismissed for this organization" do
    let(:cookies) { {"donation_ask_dismissed_org_#{organization.id}" => "1"} }

    it "does not render" do
      expect(component.to_html).to be_blank
    end
  end

  context "when dismissed for a different organization" do
    let(:cookies) { {"donation_ask_dismissed_org_#{organization.id + 1}" => "1"} }

    it "renders" do
      expect(component.text).to include "Bike Index has always been free."
    end
  end
end
