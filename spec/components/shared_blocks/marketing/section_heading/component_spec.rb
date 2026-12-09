# frozen_string_literal: true

require "rails_helper"

RSpec.describe SharedBlocks::Marketing::SectionHeading::Component, type: :component do
  let(:options) { {heading: "Questions"} }
  let(:component) { render_inline(described_class.new(**options)) }

  it "renders only the heading" do
    expect(component.css("h2").text).to match "Questions"
    expect(component.css("p").count).to eq 0
  end

  context "with an intro" do
    let(:options) { {heading: "Registration", intro: "One registry"} }

    it "renders it below the heading" do
      expect(component.css("h2 + p").text).to match "One registry"
    end
  end
end
