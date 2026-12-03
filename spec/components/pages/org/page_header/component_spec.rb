# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pages::Org::PageHeader::Component, type: :component do
  let(:enabled_feature_slugs) { %w[show_bulk_import csv_exports] }
  let(:organization) { FactoryBot.create(:organization_with_organization_features, enabled_feature_slugs:) }
  let(:current_user) { FactoryBot.create(:organization_admin, organization:) }
  let(:url) { "/o/#{organization.to_param}/bulk_imports" }
  let(:component) do
    with_request_url(url) { render_inline(described_class.new(organization:, current_user:, text: "Bulk Imports")) }
  end
  let(:eyebrow) { component.at_css("header > p:first-child")&.text&.strip }

  it "names the menu group as the eyebrow, with the organization bold in the title" do
    expect(eyebrow).to eq "Bulk Imports & Exports"
    expect(component.at_css("h1").text.squish).to eq "#{organization.short_name} Bulk Imports"
    expect(component.at_css("h1 strong").text).to eq organization.short_name
  end

  context "below a section's index" do
    let(:url) { "/o/#{organization.to_param}/exports/12" }
    it "is the section's group" do
      expect(eyebrow).to eq "Bulk Imports & Exports"
    end
  end

  context "on a show page below a link that covers only its index" do
    let(:enabled_feature_slugs) { %w[impound_bikes parking_notifications] }
    let(:url) { "/o/#{organization.to_param}/parking_notifications/12" }
    it "is the link's group" do
      expect(eyebrow).to eq "Parking Notifications"
    end
  end

  context "on a page no group holds" do
    let(:url) { "/o/#{organization.to_param}/hot_sheet" }
    it "has no eyebrow" do
      expect(component.at_css("header > p:first-child")).to be_nil
      expect(component.at_css("h1")).to be_present
    end
  end

  context "on a top-level link's page below a group's link" do
    let(:url) { "/o/#{organization.to_param}/registrations/new" }
    it "has no eyebrow" do
      expect(component.at_css("header > p:first-child")).to be_nil
    end
  end

  context "where groups share a path and differ by params" do
    let(:enabled_feature_slugs) { %w[impound_bikes parking_notifications] }
    let(:url) { "/o/#{organization.to_param}/parking_notifications/new?kind=impound_notification" }
    it "matches the params" do
      expect(eyebrow).to eq "Impounded Vehicles"
    end

    context "without the param" do
      let(:url) { "/o/#{organization.to_param}/parking_notifications/new" }
      it "is the other group" do
        expect(eyebrow).to eq "Parking Notifications"
      end
    end
  end

  context "with a block title, subtitle and actions" do
    let(:component) do
      with_request_url(url) do
        render_inline(described_class.new(organization:, current_user:, subtitle: "Imported Tuesday")) do |header|
          header.with_actions { "<a href=\"/superadmin\">superadmin</a>".html_safe }
          "Bulk Import <em>#12</em>".html_safe
        end
      end
    end

    it "renders them" do
      expect(component.at_css("h1").text.squish).to eq "#{organization.short_name} Bulk Import #12"
      expect(component.at_css("h1 em").text).to eq "#12"
      expect(component.at_css("header a[href='/superadmin']")).to be_present
      expect(component.at_css("header > p:last-child").text.strip).to eq "Imported Tuesday"
    end
  end
end
