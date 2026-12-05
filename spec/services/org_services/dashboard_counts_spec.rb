require "rails_helper"

RSpec.describe OrgServices::DashboardCounts do
  let(:organization) { FactoryBot.create(:organization, kind: "bike_shop") }
  let(:manufacturer) { FactoryBot.create(:manufacturer, name: "Trek") }
  let(:time_range) { (Time.current - 1.year)..Time.current }
  let(:blocks) { Pages::Org::Dashboard::Index::Component.blocks(organization) }
  let(:organization_bikes) { Bike.unscoped.current.where(id: organization.bike_organizations.select(:bike_id)) }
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
        FactoryBot.create(:organization_with_regional_bike_counts, kind: "bike_shop", location_latitude: 37.906,
          location_longitude: -122.545)
      end
      let!(:organization_child) { FactoryBot.create(:organization, name: "Child shop", parent_organization: organization) }
      let!(:organization_nearby) do
        FactoryBot.create(:organization, name: "Nearby shop", location_latitude: 37.91, location_longitude: -122.54)
      end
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
