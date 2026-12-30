require "rails_helper"

RSpec.describe RecordOfficerLookupJob, type: :job do
  let(:uuid) { SecureRandom.uuid }
  let(:result) do
    {"entry_method" => "model_search", "bikebook_model_id" => "m/aventon/2022/level-2", "manufacturer_class" => "class_2",
     "answers" => {"throttle" => "yes", "throttle_speed" => 21}, "result_class" => "not_e_bike", "mismatch" => true,
     "mismatch_reasons" => ["throttle_speed_over_spec"], "region" => "US-CA", "city" => "Mill Valley"}
  end

  it "creates the lookup once, and a later step updates it whichever runs first" do
    expect {
      described_class.new.perform(uuid, result)
      described_class.new.perform(uuid, result)
    }.to change(OfficerLookup, :count).by 1
    lookup = OfficerLookup.last
    expect(lookup).to have_attributes(uuid:, entry_method: "model_search", mismatch_reasons: ["throttle_speed_over_spec"],
      answers: {"throttle" => "yes", "throttle_speed" => 21}, serial_checked: false, user_id: nil, organization_id: nil)
    created_at = lookup.created_at

    described_class.new.perform(uuid, {"serial_checked" => true, "stolen_match" => true})
    expect(lookup.reload).to have_attributes(serial_checked: true, stolen_match: true, result_class: "not_e_bike", created_at:)

    other = SecureRandom.uuid
    described_class.new.perform(other, {"sent_to_bikebook" => true})
    described_class.new.perform(other, result.merge("bikebook_model_id" => nil, "search_text" => "Northline Trail X"))
    expect(OfficerLookup.find_by(uuid: other)).to have_attributes(sent_to_bikebook: true, search_text: "Northline Trail X", region: "US-CA")
  end
end
