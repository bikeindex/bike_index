# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pages::Org::Dashboard::Index::Component, type: :component do
  let(:organization) { FactoryBot.create(:organization, kind:, name: "Mill Valley PD") }
  let(:kind) { "law_enforcement" }
  let(:current_user) { FactoryBot.create(:organization_admin, organization:) }
  let(:area) { true }
  let(:only_organization) { false }
  let(:compare) { true }
  let(:keys) { %i[registrations motorized stolen recovered recovery_value stickers parking_notifications impounded registered_at_sale] }
  let(:stats) { keys.to_h { [it, ComponentStructs::PriorYearStat.new(count: 50, previous_count: (40 if compare))] } }
  let(:details) do
    {course_completions: 12, claimed: 20, ever_registered: 300, parking_resolved: 5, impound_claimed: 2, exports: 3,
     recovery_values: {owner_count: 1, owner_value: 1_000, average_count: 2, average_value: 4_206},
     pos: {sold: 80, last_sale_at: Time.current}, top_brands: [{name: "Trek", count: 9}, {name: "Giant", count: 3}]}
  end
  let(:months) do
    11.downto(0).map { {month: (Time.current - it.months).to_date.beginning_of_month, count: 12 - it, previous_count: 1} }
  end
  let(:component) do
    render_inline(described_class.new(organization:, current_user:, period: "year", start_time: Time.current - 1.year, end_time: Time.current,
      area:, distance: 10, only_organization:, compare:, stats:, details:, months:))
  end
  let(:text) { component.text.squish }

  it "renders the police version, counting the area" do
    expect(component.at_css("h1").text.squish).to eq "Police Dashboard"
    expect(text).to include("Bikes and e-vehicles registered within 10 miles.", "Registered within 10 miles",
      "+25% vs 40 prior year", "New no prior-year data", "+25% vs $40 prior year", "Impounded", "N/A", "Impound is not set up")
    expect(component.css("input[type=number][name=search_distance]").first["disabled"]).to be_nil
    expect(text).to_not include("E-vehicles registered", "Stickers assigned", "Registered at sale", "Top brands",
      "Staff time saved estimator", "Climate impact estimator", "Export data")
    expect(component.css(".twwiderow-3")).to be_blank
  end

  context "showing only the organization's bikes, without comparing" do
    let(:only_organization) { true }
    let(:compare) { false }

    it "disables the distance and drops the comparisons" do
      expect(text).to include("Bikes and e-vehicles registered with your organization only.", "Total registered")
      expect(component.css("input[type=number][name=search_distance]").first["disabled"]).to eq "disabled"
      expect(text).to_not include("vs 40", "no prior-year data")
    end
  end

  context "university" do
    let(:kind) { "school" }
    let(:area) { false }

    it "renders the university version" do
      expect(component.at_css("h1").text.squish).to eq "University Dashboard"
      expect(component.css("input[type=number][name=search_distance]")).to be_blank
      expect(text).to include("E-vehicles registered", "Stickers assigned", "Parking notifications",
        "5 resolved by the owner (10%)", "Staff time saved estimator", "Climate impact estimator", "12 in")
      expect(component.css("[data-org--staff-time-estimator-target=minutes]").map { it["data-count"] })
        .to eq %w[50 50 50 50 3]
    end
  end

  context "bike shop" do
    let(:kind) { "bike_shop" }

    it "prompts to connect a POS and ranks the shop's brands" do
      expect(component.at_css("h1").text.squish).to eq "Bike Shop Dashboard"
      expect(text).to include("Register every bike you sell, automatically.", "Top brands",
        "Bikes registered by Mill Valley PD in this period.")
      expect(component.css("a").to_h { [it.text.squish, it["href"]] })
        .to include("Connect Lightspeed" => "/lightspeed", "Connect Ascend" => "/ascend")
      expect(component.css("ol li").map { it.text.squish }).to eq ["1 Trek 9", "2 Giant 3"]
      expect(component.css(".twwiderow-3")).to be_present
    end

    context "with a POS connected" do
      before { organization.update_column(:pos_kind, Organization::POS_KIND_ENUM[:ascend_pos]) }

      it "renders the sales" do
        expect(text).to include("POS connected", "63% of bikes sold", "30 sold without registering",
          "Counts only Mill Valley PD’s own sales")
        expect(text).to_not include("Register every bike you sell")
      end
    end
  end
end
