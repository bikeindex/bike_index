# frozen_string_literal: true

require "rails_helper"

RSpec.describe Atoms::Admin::Badges::UserEventKind::Component, type: :component do
  let(:component) { render_inline(described_class.new(kind:)) }
  let(:kind) { "out_of_organization_phone_reveal" }

  it "renders the humanized kind and a tooltip explaining it" do
    expect(component.text).to match(/Non-org phone reveal/)
    expect(component.css("[role='tooltip']").text).to match(/Show phone.*deduped within 1 hour/)
  end

  context "sticker_scan" do
    let(:kind) { "sticker_scan" }

    it "isn't deduped" do
      expect(component.text).to match(/Sticker scan/)
      expect(component.css("[role='tooltip']").text).to eq "An org member scanned a sticker"
    end
  end

  it "has a color and description for every kind" do
    expect(described_class::COLORS.keys).to match_array UserEvent.kinds.keys
    expect(described_class::DESCRIPTIONS.keys).to match_array UserEvent.kinds.keys
  end
end
