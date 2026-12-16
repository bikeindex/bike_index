# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Identify", :js, type: :system do
  before { stub_bikebook_catalog }
  after { WebMock.reset! }

  it "reads QR codes, and marks the answers that differ from Bike Book" do
    visit "/identify?state=US-CA"
    expect(page).to have_button("Scan a QR code")

    read = ->(text) { JSON.parse(page.evaluate_script("import('utils/qr_link').then(({ readQrLink }) => JSON.stringify(readQrLink(#{text.to_json}, ['bikeindex.org'])))")) }
    expect(read.call("https://bikeindex.org/bikes/scanned/A40340")).to eq("sticker" => "A40340")
    expect(read.call("https://bikeindex.org/s/A40340")).to eq("sticker" => "A40340")
    expect(read.call("https://bikeindex.org/bikes/scanned?scanned_id=A40340")).to eq("sticker" => "A40340")
    expect(read.call("https://northlinebikes.com/trail-x?ref=sticker")).to eq("url" => "https://northlinebikes.com/trail-x?ref=sticker", "host" => "northlinebikes.com")
    expect(read.call("https://bikeindex.org/news")).to eq("url" => "https://bikeindex.org/news", "host" => "bikeindex.org")
    expect([read.call("javascript:alert(1)"), read.call("ftp://bikeindex.org/s/A1"), read.call("A40340")]).to all(be_nil)

    visit "/identify/check?state=US-CA&vehicle_models=m/aventon/2022/level-2"
    throttle = find("[data-identify--check-target='question']", text: "Has a throttle?")
    expect(throttle).to have_text("Bike Book").and have_no_text("You changed this").and have_no_text("Bike Book lists")

    throttle.find("label", exact_text: "No").click
    expect(throttle).to have_text("You changed this").and have_text("Bike Book lists Yes for this model.")
    throttle.find("label", exact_text: "Yes").click
    expect(throttle).to have_text("Bike Book").and have_no_text("You changed this").and have_no_text("Bike Book lists")

    click_button "See result"
    expect(page).to have_css("h1", text: "Class 2 e-bike")
  end
end
