require "rails_helper"

RSpec.describe OrgServices::DashboardCounts do
  let(:organization) { FactoryBot.create(:organization, kind: "bike_shop") }
  let(:manufacturer) { FactoryBot.create(:manufacturer, name: "Trek") }
  let(:time_range) { (Time.current - 1.year)..Time.current }
  let(:blocks) { Pages::Org::Dashboard::Index::Component.blocks(organization) }
  let(:organization_bikes) { described_class.organization_bikes(organization) }
  let(:area_bikes) { Bike.unscoped.current }
  let!(:bike) do
    FactoryBot.create(:bike_ascend_pos, creation_organization: organization, manufacturer:,
      propulsion_type: "pedal-assist", created_at: Time.current - 2.months)
  end
  let!(:bike_prior_year) { FactoryBot.create(:bike_organized, creation_organization: organization, created_at: Time.current - 14.months) }
  let!(:bike_nearby) { FactoryBot.create(:bike, created_at: Time.current - 1.month) }
  let!(:stolen_record) do
    FactoryBot.create(:stolen_record_recovered, bike:, estimated_value: 1_000, recovered_at: Time.current - 1.month)
  end
  # Recovered in the period, but reported stolen before it
  let!(:stolen_record_older) do
    FactoryBot.create(:stolen_record_recovered, bike: bike_prior_year, created_at: Time.current - 26.months,
      recovered_at: Time.current - 1.month)
  end
  let!(:bulk_import) do
    FactoryBot.create(:bulk_import_ascend, organization:, import_errors: {"line" => [[2, ["no email"]], [3, ["no email"]]]})
  end

  describe "stats" do
    it "counts the period beside the year before it" do
      stats = described_class.stats(organization:, bikes: organization_bikes, time_range:, compare: true, blocks:)

      expect(stats.transform_values(&:to_h)).to eq(
        registrations: {count: 1, previous_count: 1, without_history: false},
        motorized: {count: 1, previous_count: 0, without_history: false},
        stolen: {count: 1, previous_count: 0, without_history: false},
        recovered: {count: 1, previous_count: 0, without_history: false},
        recovery_value: {count: 1_000, previous_count: 0, without_history: false},
        registered_at_sale: {count: 1, previous_count: 0, without_history: false}
      )
    end

    context "in the area, without comparing" do
      it "counts every registration and skips the prior year" do
        stats = described_class.stats(organization:, bikes: area_bikes, time_range:, compare: false, blocks:)

        expect(stats[:registrations].count).to eq 2
        expect(stats[:registrations].compared?).to be_falsey
      end
    end
  end

  describe "details" do
    it "counts POS sales and the organization's own brands, whatever the area" do
      details = described_class.details(organization:, bikes: area_bikes, time_range:, blocks:, area: true)

      expect(details[:recovery_values]).to eq(owner_count: 1, owner_value: 1_000, average_count: 0, average_value: 0)
      expect(details[:pos][:sold]).to eq 3
      expect(details[:pos][:last_sale_at]).to be_within(5).of bike.created_at
      expect(details[:top_brands]).to eq([{name: "Trek", count: 1}])
      expect(details[:ever_registered]).to eq 3
      expect(details.slice(:parking_resolved, :impound_claimed, :exports).compact).to eq({})
      expect(details[:related_organizations]).to eq([])
    end

    context "with claimed registrations" do
      let(:member) { FactoryBot.create(:organization_user, organization:) }
      let!(:bike_member) do
        FactoryBot.create(:bike_organized, :with_ownership_claimed, creation_organization: organization, user: member,
          claimed_at: Time.current - 1.month)
      end
      let!(:bike_claimed) do
        FactoryBot.create(:bike_organized, :with_ownership_claimed, creation_organization: organization,
          claimed_at: Time.current - 1.month)
      end

      it "doesn't count a registration claimed by the organization's own member" do
        details = described_class.details(organization:, bikes: organization_bikes, time_range:, blocks:, area: false)

        expect(details[:claimed]).to eq 1
      end
    end

    context "with child and nearby organizations" do
      let(:organization) do
        FactoryBot.create(:organization_with_regional_bike_counts, kind: "bike_shop")
      end
      let!(:organization_child) { FactoryBot.create(:organization, name: "Child shop", parent_organization: organization) }
      let!(:organization_nearby) { FactoryBot.create(:organization, name: "Nearby shop") }
      let!(:bike_child) { FactoryBot.create(:bike_organized, creation_organization: organization_child, created_at: Time.current - 1.month) }

      it "counts each one's registrations in the period" do
        organization.update(updated_at: Time.current)
        organization.update_columns(location_latitude: 37.906, location_longitude: -122.545)
        organization_nearby.update_columns(location_latitude: 37.91, location_longitude: -122.54)
        details = described_class.details(organization: organization.reload, bikes: organization_bikes, time_range:,
          blocks:, area: false)

        expect(details[:related_organizations]).to eq([
          {organization: organization_child, child: true, count: 1},
          {organization: organization_nearby, child: false, count: 0}
        ])
      end
    end
  end

  context "verified manufacturer" do
    let(:organization) do
      FactoryBot.create(:organization_with_organization_features, kind: "bike_manufacturer", manufacturer_id: manufacturer.id,
        enabled_feature_slugs: ["official_manufacturer"])
    end
    let(:manufacturer_bikes) { Bike.unscoped.current.where(manufacturer_id: manufacturer.id) }
    let(:year) { Time.current.year }
    let(:details) { described_class.details(organization:, bikes: manufacturer_bikes, time_range:, blocks:, area: true) }

    def bikebook_model(name, first_year:, final_year: nil, markets: ["US"], data: nil, manufacturer: self.manufacturer)
      catalog_id = "m/#{manufacturer.slug}/#{first_year}/#{name.parameterize}"
      BikebookModel.create!(catalog_id:, manufacturer:, name:, model_slug: name.parameterize, first_year:, final_year:,
        markets:, data: data&.then { {catalog_id => it} })
    end

    describe "bikebook" do
      let(:complete) do
        {"years" => {year.to_s => {"original_msrp" => 150_000}}, "sizes" => [{"name" => "M", "geometry" => {"reach" => 400}}]}
      end
      before do
        bikebook_model("Complete", first_year: year - 3, data: complete)
        bikebook_model("Complete e-bike", first_year: year, data: complete.merge("motors" =>
          [{"operating_modes" => [{"mode" => "assist", "e_vehicle_classifications" => ["evc/us/class-1"]}]}]))
        # Priced in Canada, sized with no geometry, and a motor with no US class
        bikebook_model("Gaps", first_year: year - 1, final_year: year - 1, data: {
          "years" => {(year - 1).to_s => {"original_msrp" => 200_000, "original_msrp_currency" => "CAD"}},
          "sizes" => [{"name" => "M", "geometry" => {}}],
          "motors" => [{"operating_modes" => [{"mode" => "assist", "e_vehicle_classifications" => ["evc/ca/power-assisted-bicycle"]}]}]
        })
        # Not sold in the US, so it has no US gaps
        bikebook_model("Swiss", first_year: year, markets: ["CH"], data: {"motors" => [{}]})
        bikebook_model("Unsynced", first_year: year)
        bikebook_model("Old", first_year: 2009, final_year: year - 2)
        bikebook_model("Deleted", first_year: 2001).destroy
        bikebook_model("Other brand", first_year: 2000, manufacturer: FactoryBot.create(:manufacturer))
      end

      it "counts the manufacturer's models, and the gaps in those sold in the years around now" do
        expect(details[:bikebook]).to eq(count: 6, first_year: 2009, final_year: year, years: (year - 1)..(year + 1),
          current: 5, current_e_vehicles: 3, without_us_price: 1, without_geometry: 2, e_vehicles_without_us_class: 1)
      end
    end

    describe "top_models" do
      let(:model_popular) { bikebook_model("Synapse", first_year: year - 2) }
      let(:model_rare) { bikebook_model("Synapse", first_year: year - 6, final_year: year - 3) }
      before do
        FactoryBot.create_list(:bike, 10, manufacturer:, created_at: Time.current - 1.month)
          .each { VehicleSpecification.create!(bike_obj: it, bikebook_model: model_popular) }
        FactoryBot.create_list(:bike, 2, manufacturer:, created_at: Time.current - 1.month)
          .each { VehicleSpecification.create!(bike_obj: it, bikebook_model: model_rare) }
        # Registered before the period, and with no model picked
        VehicleSpecification.create!(bike_obj: FactoryBot.create(:bike, manufacturer:, created_at: Time.current - 2.years),
          bikebook_model: model_rare)
        VehicleSpecification.create!(bike_obj: FactoryBot.create(:bike, manufacturer:), bikebook_market: "US")
      end

      it "ranks the period's bikes by Bike Book model, hiding a count under 10" do
        expect(details[:top_models]).to eq([{model: model_popular, count: 10}, {model: model_rare, count: nil}])
        expect(details[:ever_registered]).to eq 15
        # A brand never sees whether owners claimed their registrations
        expect(details[:claimed]).to be_nil
      end
    end
  end

  describe "months" do
    it "returns the twelve months ending with the period, beside the year before" do
      months = described_class.months(bikes: organization_bikes, end_time: time_range.last)

      expect(months.count).to eq 12
      expect(months.last[:month]).to eq Time.current.to_date.beginning_of_month
      expect(months.sum { it[:count] }).to eq 1
      expect(months.sum { it[:previous_count] }).to eq 1
    end
  end
end
