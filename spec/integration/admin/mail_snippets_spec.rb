# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin mail snippets", :js, type: :system do
  let(:superuser) { FactoryBot.create(:superuser) }
  let(:mail_snippet) { FactoryBot.create(:mail_snippet, kind: :custom, subject: "Saved subject", body: "Saved body") }

  before do
    Organization.example # Read replica
    sign_in(superuser)
  end

  it "keeps a draft across a reload, saves it, and reverts a later draft" do
    visit "/admin/mail_snippets/#{mail_snippet.id}/edit"
    expect(page).to_not have_content("You have unsaved changes")
    fill_in "mail_snippet_subject", with: "Draft subject"
    fill_in "mail_snippet_body", with: "Draft body"
    expect(page).to have_content("You have unsaved changes")
    refresh
    expect(page).to have_field("mail_snippet_subject", with: "Draft subject", wait: 10)
    expect(page).to have_field("mail_snippet_body", with: "Draft body")
    expect(page).to have_content("You have unsaved changes")

    click_button "Update"
    expect(page).to have_content("Snippet Saved!", wait: 10)
    expect(mail_snippet.reload).to have_attributes(subject: "Draft subject", body: "Draft body")
    expect(page).to_not have_content("You have unsaved changes")

    fill_in "mail_snippet_body", with: "A draft to throw away"
    click_button "Revert to saved version"
    expect(page).to have_field("mail_snippet_body", with: "Draft body")
    expect(page).to_not have_content("You have unsaved changes")
    refresh
    expect(page).to have_field("mail_snippet_body", with: "Draft body")
    expect(page).to_not have_content("You have unsaved changes")
  end
end
