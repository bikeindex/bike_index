# frozen_string_literal: true

require "rails_helper"

RSpec.describe BlogEditorBody do
  describe "to_editor" do
    it "renders markdown, and leaves HTML" do
      expect(described_class.to_editor("## Hi\n\n<p>There</p>")).to eq("<h2>Hi</h2>\n\n<p>There</p>\n")
    end
  end

  describe "from_editor" do
    let(:blog) { FactoryBot.create(:blog) }
    let(:blob) do
      ActiveStorage::Blob.create_and_upload!(io: File.open(Rails.root.join("spec/fixtures/bike_photo-landscape.jpeg")),
        filename: "landscape.jpeg", content_type: "image/jpeg")
    end
    let(:attachment) do
      %(<action-text-attachment sgid="#{blob.attachable_sgid}" url="/rails/active_storage/blobs/x/landscape.jpeg" ) +
        %(caption="A &quot;bike&quot;" content-type="image/jpeg" filename="landscape.jpeg" presentation="gallery"></action-text-attachment>)
    end
    let(:html) { "<p>Before</p>#{attachment}<p>After 1 &lt; 2</p>" }

    it "makes an uploaded image one of the blog's public images" do
      result = described_class.from_editor(blog, html)
      public_image = blog.public_images.sole
      expect(public_image.file.blob).to eq blob
      expect(result).to eq(%(<p>Before</p><figure><img class="post-image" src="#{public_image.image_url}" alt="A &quot;bike&quot;"></figure><p>After 1 &lt; 2</p>))

      # saving again doesn't duplicate it
      expect(described_class.from_editor(blog, html)).to eq result
      expect(blog.public_images.count).to eq 1
    end

    context "with an image that was already in the body" do
      let(:attachment) { %(<action-text-attachment url="https://files.bikeindex.org/a.jpg" content-type="image/*" caption=""></action-text-attachment>) }

      it "keeps its url" do
        expect(described_class.from_editor(blog, html))
          .to eq(%(<p>Before</p><figure><img class="post-image" src="https://files.bikeindex.org/a.jpg" alt=""></figure><p>After 1 &lt; 2</p>))
        expect(blog.public_images.count).to eq 0
      end
    end

    it "leaves a body with no attachments alone" do
      expect(described_class.from_editor(blog, "Some *markdown* > quoted")).to eq "Some *markdown* > quoted"
    end
  end
end
