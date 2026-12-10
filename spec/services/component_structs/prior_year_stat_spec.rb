require "rails_helper"

RSpec.describe ComponentStructs::PriorYearStat do
  let(:stat) { described_class.new(count:, previous_count:) }

  describe "percent_display" do
    context "under 10%" do
      let(:count) { 3_968 }
      let(:previous_count) { 3_950 }

      it "shows one decimal" do
        expect(stat.compared?).to be_truthy
        expect(stat.new?).to be_falsey
        expect(stat.down?).to be_falsey
        expect(stat.percent_display).to eq "+0.5%"
      end
    end

    context "down 10% or more" do
      let(:count) { 900 }
      let(:previous_count) { 10_000 }

      it "shows a whole number with a real minus sign" do
        expect(stat.down?).to be_truthy
        expect(stat.percent_display).to eq "−91%"
      end
    end

    context "over 1,000%" do
      let(:count) { 15_856 }
      let(:previous_count) { 1_200 }

      it "delimits" do
        expect(stat.percent_display).to eq "+1,221%"
      end
    end

    context "unchanged at zero" do
      let(:count) { 0 }
      let(:previous_count) { 0 }

      it "isn't new" do
        expect(stat.new?).to be_falsey
        expect(stat.percent_display).to eq "+0.0%"
      end
    end
  end

  context "growth from an empty prior year" do
    let(:count) { 6 }
    let(:previous_count) { 0 }

    it "is new" do
      expect(stat.new?).to be_truthy
    end
  end

  context "not compared" do
    let(:count) { 6 }
    let(:previous_count) { nil }

    it "is neither compared nor new" do
      expect(stat.compared?).to be_falsey
      expect(stat.new?).to be_falsey
    end
  end

  context "without_history" do
    let(:stat) { described_class.new(count: 0, previous_count: 0, without_history: true) }

    it "is new" do
      expect(stat.new?).to be_truthy
    end
  end
end
