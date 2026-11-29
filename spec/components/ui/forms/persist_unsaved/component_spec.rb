# frozen_string_literal: true

require "rails_helper"

RSpec.describe UI::Forms::PersistUnsaved::Component, type: :component do
  let(:component) { render_inline(described_class.new) }

  it "renders hidden, as the form-persist target, with a button that reverts" do
    expect(component).to have_css("[data-form-persist-target='unsaved'][class~='tw:hidden']",
      text: "You have unsaved changes. They are saved in the browser, even if reloading.", visible: :all)
    expect(component).to have_css("button[data-action='form-persist#revert']", text: "Revert to saved version", visible: :all)
  end
end
