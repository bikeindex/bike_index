# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pages::Org::Dashboard::Index::Component, type: :component do
  let(:organization) { FactoryBot.create(:organization, kind:, name: "Mill Valley PD") }
  let(:kind) { "law_enforcement" }
  let(:current_user) { FactoryBot.create(:organization_admin, organization:) }
  let(:area) { true }
  let(:only_organization) { false }
  let(:compare) { true }
  let(:period) { "year" }
  let(:related_organizations) { [] }
  let(:keys) { %i[registrations motorized stolen recovered recovery_value stickers parking_notifications impounded registered_at_sale] }
  let(:stats) { keys.to_h { [it, ComponentStructs::PriorYearStat.new(count: 50, previous_count: (40 if described_class.comparing?(compare, period)))] } }
  let(:details) do
    {course_completions: 12, claimed: 20, ever_registered: 300, parking_resolved: 5, impound_claimed: 2, exports: 3,
     recovery_values: {owner_count: 1, owner_value: 1_000, average_count: 2, average_value: 4_206},
     pos: {sold: 80, last_sale_at: Time.current}, top_brands: [{name: "Trek", count: 9}, {name: "Giant", count: 3}],
     related_organizations:}
  end
  let(:months) do
    11.downto(0).map { {month: (Time.current - it.months).to_date.beginning_of_month, count: 12 - it, previous_count: 1} }
  end
  let(:component) do
    render_inline(described_class.new(organization:, current_user:, period:, start_time: Time.current - 1.year, end_time: Time.current,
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
    expect(text).to_not include("Related organizations")
  end

  context "all time" do
    let(:period) { "all" }

    it "drops the comparisons, keeping the preference for the next period" do
      expect(text).to_not include("vs 40", "no prior-year data")
      expect(component.at_css("#dashboard-compare")["disabled"]).to eq "disabled"
      expect(component.at_css("#dashboard-compare")["checked"]).to eq "checked"
      expect(component.at_css("input[type=hidden][name=search_compare]")["value"]).to eq "1"
    end
  end

  context "with child and nearby organizations" do
    let(:organization_member) { FactoryBot.create(:organization, name: "Member child", parent_organization: organization) }
    let(:organization_other) { FactoryBot.create(:organization, name: "Other child", parent_organization: organization) }
    let(:organization_nearby) { FactoryBot.create(:organization, name: "Nearby shop") }
    let(:related_organizations) do
      [{organization: organization_member, child: true, count: 4}, {organization: organization_other, child: true, count: 2},
        {organization: organization_nearby, child: false, count: 1}]
    end
    before { FactoryBot.create(:organization_role_claimed, user: current_user, organization: organization_member) }

    it "lists them, linking the child dashboards the user can see" do
      expect(text).to include("Related organizations")
      expect(text).to match(/Member child\s*4\s*Other child\s*2\s*Nearby shop \(nearby\)\s*1/)
      expect(component.css("a").map { it.text.squish }).to include("Member child")
      expect(component.css("a").map { it.text.squish }).to_not include("Other child", "Nearby shop")
    end
  end

  context "superuser" do
    let(:current_user) { FactoryBot.create(:superuser) }

    it "renders no export link without csv_exports" do
      expect(text).to_not include("Export data")
    end

    context "with csv_exports" do
      let(:organization) do
        FactoryBot.create(:organization_with_organization_features, kind:, enabled_feature_slugs: ["csv_exports"])
      end

      it "links to the export" do
        expect(component.css("a").map { it.text.squish }).to include("Export data")
      end
    end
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
      expect(component.css("[data-org--staff-time-estimator-target=minutes]").map { [it["data-count"], it["placeholder"], it["value"]] })
        .to eq [%w[50 4], %w[50 1], %w[50 6], %w[50 15], %w[3 30]].map { it + [nil] }
      expect(component.css("form[data-controller~=form-persist]").map { it["id"] }).to eq %w[dashboard_staff_time dashboard_climate]
    end
  end

  context "verified manufacturer" do
    let(:manufacturer) { FactoryBot.create(:manufacturer, name: "Cannondale") }
    let(:organization) do
      FactoryBot.create(:organization_with_organization_features, kind: "bike_manufacturer", name: "Cannondale",
        manufacturer_id: manufacturer.id, enabled_feature_slugs: ["official_manufacturer"])
    end
    let(:area) { false }
    let(:only_organization) { true }

    it "renders the manufacturer version, counting every bike of the brand" do
      expect(described_class.version(organization)).to eq :manufacturer
      expect(component.at_css("h1").text.squish).to eq "Manufacturer Dashboard"
      expect(text).to include("Every Cannondale bike and e-vehicle registered on Bike Index, by anyone. Totals only: no owner details.",
        "Cannondale bikes ever registered, not including deleted")
      # A brand never sees whether owners claimed their registrations
      expect(text).to_not include("Climate impact estimator", "Top brands", "Registered at sale", "claimed")
    end

    context "without official_manufacturer" do
      let(:organization) { FactoryBot.create(:organization, kind: "bike_manufacturer", manufacturer_id: manufacturer.id) }

      it "is not the manufacturer version" do
        expect(described_class.version(organization)).to eq :city
      end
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
