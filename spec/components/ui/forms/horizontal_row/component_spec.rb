# frozen_string_literal: true

require "rails_helper"

RSpec.describe UI::Forms::HorizontalRow::Component, type: :component do
  it "renders the content in the field column" do
    component = render_inline(described_class.new(html_options: {data: {controller: "example"}})) { "Some content" }
    expect(component).to have_css("div.tw\\:mb-6.tw\\:sm\\:grid[data-controller='example'] > div.tw\\:sm\\:col-start-2", text: "Some content")
    expect(component).to_not have_css(".twlabel")
  end

  it "renders a label beside the content" do
    component = render_inline(described_class.new(wrapper_class: "")) do |row|
      row.with_label(id: "role_label", beside_input: true) { "Role" }
      "Some content"
    end
    expect(component).to have_css("span#role_label.twlabel.tw\\:sm\\:pt-2", text: "Role")
    expect(component).to have_css("div.tw\\:sm\\:col-span-2:not(.tw\\:sm\\:col-start-2)", text: "Some content")
    expect(component).to_not have_css(".tw\\:mb-6")
  end
end
