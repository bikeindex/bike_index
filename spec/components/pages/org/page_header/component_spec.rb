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
  let(:eyebrow_strong) { component.at_css("header > p:first-child strong").text }
  # The menu group, after the organization's name
  let(:eyebrow) { component.at_css("header > p:first-child").text.squish.delete_prefix(eyebrow_strong).strip }

  it "names the organization in bold, then the menu group, in the eyebrow" do
    expect(eyebrow_strong).to eq organization.short_name
    expect(eyebrow).to eq "Bulk Imports & Exports"
    expect(component.at_css("h1").text.squish).to eq "Bulk Imports"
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

  context "with the organization's id in the URL" do
    let(:url) { "/o/#{organization.id}/exports/12" }
    it "is the group of the slug's page" do
      expect(eyebrow).to eq "Bulk Imports & Exports"
    end
  end

  context "in a group whose label names the organization" do
    let(:url) { "/o/#{organization.to_param}/manage" }
    it "leaves the organization out of the eyebrow" do
      expect(eyebrow).to eq "Settings"
    end
  end

  context "on a page no group holds" do
    let(:url) { "/o/#{organization.to_param}/hot_sheet" }
    it "is Admin" do
      expect(eyebrow_strong).to eq organization.short_name
      expect(eyebrow).to eq "Admin"
    end
  end

  context "on a top-level link's page below a group's link" do
    let(:url) { "/o/#{organization.to_param}/registrations/new" }
    it "is Admin, not the group it sits below" do
      expect(eyebrow).to eq "Admin"
    end
  end

  context "on a top-level link's page" do
    let(:url) { "/o/#{organization.to_param}/info" }
    it "is the link's eyebrow" do
      expect(eyebrow).to eq "Information"
    end
  end

  context "below a top-level link" do
    let(:enabled_feature_slugs) { %w[customize_emails] }
    let(:url) { "/o/#{organization.to_param}/emails/finished_registration/edit" }
    it "is the link's eyebrow" do
      expect(eyebrow).to eq "Messaging"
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
end
