# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Organized user invitations", :js, type: :system do
  let(:organization) { FactoryBot.create(:organization) }
  let(:user) { FactoryBot.create(:organization_admin, organization:) }

  before { sign_in(user) }

  it "invites each email" do
    visit new_organization_user_path(organization_id: organization.to_param)

    fill_in "Emails", with: "first@example.com\nsecond@example.com, third@example.com"
    choose "organization_role_role_member", allow_label_click: true
    expect {
      click_button "Send invitation"
      expect(page).to have_no_button("Send invitation")
    }
      .to change(OrganizationRole, :count).by 3
    expect(organization.organization_roles.pluck(:invited_email)).to include("first@example.com", "second@example.com", "third@example.com")
  end
end
