# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin news", :js, type: :system do
  let(:superuser) { FactoryBot.create(:superuser) }
  let(:blog) { FactoryBot.create(:blog, title: "Untagged post") }

  before do
    Organization.example # Read replica
    %w[Partners Theft\ prevention].each { FactoryBot.create(:content_tag, name: it) }
    sign_in(superuser)
  end

  # The tags multiselect is required, which the browser enforces only while nothing is picked
  it "keeps a body draft across a reload, requires a tag, saves both, and reverts a later draft" do
    visit "/admin/news/#{blog.to_param}/edit"
    expect(page).to_not have_content("You have unsaved changes")
    fill_in "blog_body", with: "A draft that outlived the tab"
    expect(page).to have_content("You have unsaved changes")
    refresh
    expect(page).to have_field("blog_body", with: "A draft that outlived the tab", wait: 10)
    expect(page).to have_content("You have unsaved changes")
    expect(page).to have_css('#blog_content_tag_names[aria-expanded="false"]')

    click_button "Save"
    expect(find_field("blog_content_tag_names")[:validationMessage]).to be_present
    expect(blog.reload.content_tag_names).to eq([])

    tags_field = find_field("blog_content_tag_names")
    tags_field.click
    find('[role="option"]', text: "Partners").click
    tags_field.click
    # a press on the field beside its chips leaves the open listbox's input focused
    tags_field.ancestor(".hw-combobox__main__wrapper").click(x: 4, y: 4, offset: :top_left)
    expect(page).to have_field("blog_content_tag_names", focused: true)
    find('[role="option"]', text: "Theft prevention").click
    find('[aria-label="Remove Partners"]').click
    send_keys(:escape)

    click_button "Save"
    expect(page).to have_content("Blog saved", wait: 10)
    expect(page).to have_css("[data-hw-combobox-chip]", text: "Theft prevention")
    expect(blog.reload).to have_attributes(content_tag_names: ["Theft prevention"], body: "A draft that outlived the tab")
    expect(page).to_not have_content("You have unsaved changes")

    fill_in "blog_body", with: "A draft to throw away"
    click_button "Revert to saved version"
    expect(page).to have_field("blog_body", with: "A draft that outlived the tab")
    expect(page).to_not have_content("You have unsaved changes")
    find_field("blog_body").send_keys([(RUBY_PLATFORM.include?("darwin") ? :meta : :control), "z"])
    expect(page).to have_field("blog_body", with: "A draft to throw away")
    expect(page).to have_content("You have unsaved changes")

    click_button "Revert to saved version"
    expect(page).to have_field("blog_body", with: "A draft that outlived the tab")
    refresh
    expect(page).to have_field("blog_body", with: "A draft that outlived the tab")
    expect(page).to_not have_content("You have unsaved changes")
  end
end
