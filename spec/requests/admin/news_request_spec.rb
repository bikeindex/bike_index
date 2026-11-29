require "rails_helper"

RSpec.describe Admin::NewsController, type: :request do
  let(:base_url) { "/admin/news/" }
  let(:blog) { FactoryBot.create(:blog) }
  include_context :request_spec_logged_in_as_superuser

  describe "index" do
    let!(:blog_content_tag) { FactoryBot.create(:blog_content_tag) }

    it "renders" do
      get base_url
      expect(response.status).to eq(200)
      expect(response).to render_template(:index)
      expect(response.body).to include(blog_content_tag.blog.title, blog_content_tag.content_tag.name)
    end
  end

  describe "show" do
    it "redirects to edit" do
      get "#{base_url}/#{blog.to_param}"
      expect(response).to redirect_to(edit_admin_news_path(blog.to_param))
    end
  end

  describe "edit" do
    let!(:public_image) { FactoryBot.create(:public_image, imageable: blog) }

    it "renders the blog's images, with an uploader only in the markdown interface" do
      get "#{base_url}/#{blog.to_param}/edit"
      expect(response.status).to eq(200)
      expect(response).to render_template(:edit)
      expect(response.body).to include("id=\"image-#{public_image.id}\"")
      # the visual editor uploads and embeds images itself
      expect(response.body).to_not include("data-controller=\"ui--forms--files--upload-multiple\"", "ENTER YOUR TEXT HERE")

      get "#{base_url}/#{blog.to_param}/edit", params: {legacy_form: true}
      expect(response.body).to include("id=\"image-#{public_image.id}\"", "ENTER YOUR TEXT HERE",
        "data-ui--forms--files--upload-multiple-target=\"list\"")
      # what PublicImagesController#create finds the blog back by - its id, since to_param is the slug
      expect(response.body).to include("data-ui--forms--files--upload-multiple-params-value=\"{&quot;blog_id&quot;:#{blog.id}}\"")
    end

    it "toggles to the legacy form, and remembers it" do
      get "#{base_url}/#{blog.to_param}/edit"
      expect(response.body).to include("Markdown interface", "id=\"edit_blog_#{blog.id}\"", "<lexxy-editor")
      expect(response.body).to_not include("Blog post (in markdown)")

      get "#{base_url}/#{blog.to_param}/edit", params: {legacy_form: true}
      expect(response.body).to include("Visual editor", "Blog post (in markdown)")

      get "#{base_url}/#{blog.to_param}/edit"
      expect(response.body).to include("Visual editor")

      get "#{base_url}/#{blog.to_param}/edit", params: {legacy_form: false}
      expect(response.body).to include("Markdown interface")
      expect(response.body).to_not include("Blog post (in markdown)")
    end

    context "with a listicle" do
      let(:blog) { FactoryBot.create(:blog, kind: :listicle, is_listicle: true) }

      it "only has the legacy form" do
        get "#{base_url}/#{blog.to_param}/edit"
        expect(response.body).to include("Listicles are no longer actively maintained")
        expect(response.body).to_not include("Markdown interface", "Visual editor")
      end
    end

    context "with a body the editor would strip" do
      let(:blog) { FactoryBot.create(:blog, body: %(Watch\n\n<iframe src="https://www.youtube.com/embed/x"></iframe>)) }

      it "only has the legacy form" do
        get "#{base_url}/#{blog.to_param}/edit", params: {legacy_form: false}
        expect(response.body).to include("Blog post (in markdown)", "markup the visual editor would drop")
        expect(response.body).to_not include("<lexxy-editor", "Markdown interface", "Visual editor")
      end
    end
  end

  describe "update" do
    let(:content_tag) { FactoryBot.create(:content_tag) }
    it "updates available attributes" do
      blog_attrs = {
        title: "new title thing stuff",
        body: "<p>html</p>",
        language: "en",
        content_tag_names: content_tag.name
      }
      put "#{base_url}/#{blog.to_param}", params: {blog: blog_attrs}
      blog.reload
      expect(blog.title).to eq blog_attrs[:title]
      expect(blog.body).to eq blog_attrs[:body]
      expect(blog.kind).to eq "blog"
    end
    context "with an image uploaded in the editor" do
      let(:blob) do
        ActiveStorage::Blob.create_and_upload!(io: File.open(Rails.root.join("spec/fixtures/bike_photo-landscape.jpeg")),
          filename: "landscape.jpeg", content_type: "image/jpeg")
      end

      it "saves it as one of the blog's images" do
        body = %(<p>Look</p><action-text-attachment sgid="#{blob.attachable_sgid}" content-type="image/jpeg" caption="A bike"></action-text-attachment>)
        put "#{base_url}/#{blog.to_param}", params: {blog: {body:, content_tag_names: content_tag.name}}
        expect(response).to redirect_to(edit_admin_news_url(blog))
        blog.reload
        public_image = blog.public_images.sole
        expect(blog.body).to eq(%(<p>Look</p><figure><img class="post-image" src="#{public_image.image_url}" alt="A bike"></figure>))
      end
    end
    describe "update info" do
      let(:blog_attrs) { {info_kind: true} }
      it "switches to be info" do
        put "#{base_url}/#{blog.to_param}", params: {blog: blog_attrs}
        blog.reload
        expect(blog.kind).to eq "info"
      end
    end
  end

  describe "content_tag_chips" do
    let!(:content_tag) { FactoryBot.create(:content_tag, name: "Recovery stories") }

    it "renders a chip for each existing tag" do
      post "#{base_url}/content_tag_chips", params: {combobox_values: "Recovery stories,Not a tag", for_id: "blog_content_tag_names"},
        as: :turbo_stream
      expect(response.status).to eq(200)
      expect(response.body.scan(/<span>([^<]+)<\/span>/).flatten).to eq(["Recovery stories"])
    end
  end
end
