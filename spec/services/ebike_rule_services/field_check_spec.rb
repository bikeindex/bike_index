# frozen_string_literal: true

require "rails_helper"

RSpec.describe EbikeRuleServices::FieldCheck do
  before { stub_bikebook_catalog }

  let(:california) { EbikeRuleServices::Places.find("US-CA") }
  let(:place) { california }
  let(:params) { {} }
  let(:field_check) { described_class.from_params(params, place:) }

  context "with a Class 2 model picked" do
    let(:params) { {vehicle_models: "m/aventon/2022/level-2"} }

    it "checks as the model's spec, which pre-fills its answers" do
      expect(field_check.spec_answers).to eq(pedals_work: "yes", throttle: "yes", throttle_speed: 20, assist_speed: 20, watts: 500)
      expect(field_check).to have_attributes(manufacturer_class: "class_2", result_class: "class_2", qualifies?: true,
        mismatch?: false, lost_classes: [])
      expect(field_check.lookup_attributes).to eq(bikebook_model_id: "m/aventon/2022/level-2", manufacturer_class: "class_2",
        answers: field_check.spec_answers, result_class: "class_2", mismatch: false, mismatch_reasons: [], no_label: false, region: "US-CA")
    end

    context "with its throttle reported going over 20 mph" do
      let(:params) { {vehicle_models: "m/aventon/2022/level-2", throttle_speed: "21", label: "class_2"} }

      it "doesn't match the spec, and as described isn't a Class 2 in California" do
        expect(field_check).to have_attributes(mismatch_reasons: [:throttle_speed_over_spec], result_class: "not_e_bike",
          qualifies?: false, lost_classes: [2])
        expect(field_check.changed?(:throttle_speed)).to be true
        expect(field_check.changed?(:throttle)).to be false
        expect(field_check.lookup_attributes).to include(mismatch: true, mismatch_reasons: ["throttle_speed_over_spec"],
          answers: include(throttle_speed: 21, label: "class_2"))
      end
    end

    context "with pedals that don't work, a Class 1 label and a throttle the officer isn't sure of" do
      let(:params) { {vehicle_models: "m/aventon/2022/level-2", pedals_work: "no", label: "class_1", throttle: "unsure"} }

      it "lists each difference, and goes by the spec where unsure" do
        expect(field_check).to have_attributes(mismatch_reasons: %i[pedals_not_working label_class_differs], result_class: "not_e_bike")
        expect(field_check.answers[:throttle]).to eq "yes"
        expect(field_check.lookup_attributes[:answers]).to include(throttle: "unsure", pedals_work: "no")
      end
    end

    context "with no label" do
      let(:params) { {vehicle_models: "m/aventon/2022/level-2", label: "none"} }

      it { expect(field_check).to have_attributes(mismatch?: false, lookup_attributes: include(no_label: true)) }
    end
  end

  context "with a Class 3 model with no throttle, reported with one" do
    let(:params) { {vehicle_models: "m/aventon/2026/current-adv", throttle: "yes", throttle_speed: "20"} }

    it "is out of class in California, which bars a Class 3's throttle" do
      expect(field_check).to have_attributes(manufacturer_class: "class_3", mismatch_reasons: [:throttle_added],
        result_class: "not_e_bike", lost_classes: [3])
    end

    context "in Colorado" do
      let(:place) { EbikeRuleServices::Places.find("US-CO") }

      it "is a Class 2 and 3, as Colorado's Class 3 may have a throttle to 20 mph" do
        expect(field_check).to have_attributes(mismatch_reasons: [:throttle_added], result_class: "class_3", lost_classes: [])
      end
    end
  end

  context "with a Class 1 model reported assisting to 28 mph" do
    let(:params) { {vehicle_models: "m/aventon/2026/soltera-3-adv", assist_speed: "28"} }

    it { expect(field_check).to have_attributes(mismatch_reasons: [:assist_speed_over_spec], result_class: "class_3", lost_classes: [1]) }
  end

  context "with a model that isn't an e-bike in California as sold" do
    let(:params) { {vehicle_models: "m/aventon/2025/aventure-3", label: "class_1"} }

    it "has lost no class to what was reported" do
      expect(field_check).to have_attributes(mismatch_reasons: [:label_class_differs], result_class: "not_e_bike", lost_classes: [])
    end
  end

  context "with no model" do
    let(:params) { {assist_speed: "20", throttle: "no", watts: "500", label: "class_1"} }

    it "is as described" do
      expect(field_check).to have_attributes(spec: nil, manufacturer_class: nil, result_class: "class_1", mismatch_reasons: [])
      expect(field_check.lookup_attributes).to eq(bikebook_model_id: nil, manufacturer_class: nil, result_class: "class_1",
        answers: {throttle: "no", assist_speed: 20, watts: 500, label: "class_1"}, mismatch: false, mismatch_reasons: [], no_label: false, region: "US-CA")
    end

    context "and a throttle the officer isn't sure of" do
      let(:params) { {assist_speed: "20", throttle: "unsure"} }

      it { expect(field_check).to have_attributes(as_described: nil, result_class: "unknown") }
    end

    context "assisting past 28 mph" do
      let(:params) { {assist_speed: "29", throttle: "no"} }

      it { expect(field_check.result_class).to eq "not_e_bike" }
    end

    context "with answers no question offers" do
      let(:params) { {assist_speed: "35", throttle: "maybe", label: "class_9", watts: "-5", pedals_work: ["yes"]} }

      it { expect(field_check.reported).to eq({}) }
    end
  end
end
