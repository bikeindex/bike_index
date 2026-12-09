# frozen_string_literal: true

require "rails_helper"

RSpec.describe "color scheme switcher", :js, type: :system do
  let(:user) { FactoryBot.create(:user_confirmed) }

  def emulate_os(color_scheme)
    page.driver.with_playwright_page { it.emulate_media(colorScheme: color_scheme) }
  end

  it "keeps a signed-out pick from the footer across pages" do
    emulate_os("light")
    visit "/"
    wait_for_stimulus("color-scheme")
    within("footer") { find(:label, "Dark").click }
    expect(page).to have_css("body.dark")

    visit "/about"
    expect(page).to have_css("body.dark")
    within("footer") { expect(page).to have_checked_field("Dark", visible: :all) }

    wait_for_stimulus("color-scheme")
    within("footer") { find(:label, "System").click }
    expect(page).to have_no_css("body.dark")
    emulate_os("dark")
    expect(page).to have_css("body.dark")
  end

  it "applies and saves each option as it's picked, and follows the OS on system" do
    sign_in(user)
    visit "/my_account/edit"
    expect(page).to have_checked_field("System", visible: :all)
    expect(page).to have_no_css("body.dark")

    wait_for_stimulus("color-scheme")
    within(".primary-edit-user-form") { find(:label, "Dark").click }
    expect(page).to have_css("body.dark")
    within("footer") { expect(page).to have_checked_field("Dark", visible: :all) }
    wait_for { user.reload.color_scheme_dark? }
    # It's already saved, so leaving the page mustn't warn about unsaved changes
    expect(page.evaluate_script("jQuery('.primary-edit-user-form').dirtyForms('isDirty')")).to eq false

    # Dark isn't following the OS, so a change there can't undo it
    emulate_os("light")
    expect(page).to have_css("body.dark")

    within(".primary-edit-user-form") { find(:label, "Light").click }
    expect(page).to have_no_css("body.dark")
    wait_for { user.reload.color_scheme_light? }

    within(".primary-edit-user-form") { find(:label, "System").click }
    wait_for { user.reload.color_scheme_system? }
    emulate_os("dark")
    expect(page).to have_css("body.dark")
    emulate_os("light")
    expect(page).to have_no_css("body.dark")

    within(".primary-edit-user-form") { find(:label, "Dark").click }
    wait_for { user.reload.color_scheme_dark? }
    # A reload, to check the server renders what was saved
    visit page.current_url
    expect(page).to have_checked_field("Dark", visible: :all)
    expect(page).to have_css("body.dark")
  end
end
