# frozen_string_literal: true

require "rails_helper"

RSpec.describe SharedBlocks::MainContent::Organized::Component, type: :component do
  let(:organization) { FactoryBot.build(:organization) }
  let(:action_name) { "index" }
  let(:component) do
    render_inline(described_class.new(current_organization: organization, current_user: nil,
      show_general_alert: false, controller_name:, action_name:))
  end
  let(:wrap) { component.at_css(".organized-wrap") }
  let(:contained?) { wrap.at_css("> .tw\\:max-w-7xl").present? }

  context "law enforcement without the verified features" do
    let(:organization) { FactoryBot.build(:organization, kind: "law_enforcement") }
    let(:controller_name) { "users" }

    it "renders a dismissable alert" do
      expect(component.at_css("[role=alert] a[href='mailto:gavin@bikeindex.org']")).to be_present
      expect(component.at_css("[role=alert] button[aria-label='Close']")).to be_present
    end
  end

  context "users" do
    let(:controller_name) { "users" }
    it "is a page width container in the gutter" do
      expect(wrap["class"].split).to include("twgutter", "bootstrapstyle")
      expect(contained?).to be_truthy
    end
  end

  context "registrations" do
    let(:controller_name) { "registrations" }
    it "is fluid in the gutter" do
      expect(wrap["class"].split).to include("twgutter", "bootstrapstyle")
      expect(contained?).to be_falsey
    end

    context "a bike shop without a point of sale integration" do
      let(:organization) { FactoryBot.build(:organization, id: 12, slug: "a-shop", kind: "bike_shop", pos_kind: "no_pos") }

      it "asks for a donation above the point of sale callout" do
        expect(component.text).to match(/Bike Index has always been free.*Register bikes automatically from your point of sale/m)
      end
    end

    context "new" do
      let(:action_name) { "new" }
      it "has no container or gutter" do
        expect(wrap["class"].split).to_not include("twgutter", "bootstrapstyle")
        expect(contained?).to be_falsey
      end
    end

    context "settings" do
      let(:action_name) { "settings" }
      it "is a page width container in the gutter" do
        expect(wrap["class"].split).to include("twgutter", "bootstrapstyle")
        expect(contained?).to be_truthy
      end
    end
  end

  context "parking_notifications" do
    let(:controller_name) { "parking_notifications" }
    it "is fluid in the gutter" do
      expect(wrap["class"].split).to include("twgutter", "bootstrapstyle")
      expect(contained?).to be_falsey
    end
  end
end
