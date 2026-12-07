require "rails_helper"

RSpec.describe InfoController, type: :request do
  let(:base_url) { "/info" }
  describe "show" do
    let(:blog) do
      FactoryBot.create(:blog, info_kind: true, title: "Cool info about bike things", description_abbr: "Special info desc")
    end
    it "renders" do
      get "#{base_url}/#{blog.title_slug}"
      expect(response.status).to eq(200)
      expect(response).to render_template("show")
      # Test some header tag properties
      html_response = response.body
      # This is from header tag helpers
      expect(html_response).to match(/<title>Cool info about bike things</)
      # This is pulled from the translations file
      expect(html_response).to match(/<meta.*Special info desc/)
      expect(assigns(:page_id)).to eq "news_show"
    end
    context "blog" do
      let(:blog) { FactoryBot.create(:blog) }
      it "redirects" do
        get "#{base_url}/#{blog.title_slug}"
        expect(response).to redirect_to(news_path(blog.to_param))
      end
    end
  end

  describe "get_your_stolen_bike_back" do
    let!(:blog) { FactoryBot.create(:blog, title: "How to get your stolen bike back", info_kind: true) }
    it "renders" do
      get "/info/how-to-get-your-stolen-bike-back"
      expect(assigns(:blog)&.id).to eq blog.id
      expect(response.status).to eq(200)
    end
  end

  describe "membership" do
    let!(:blog) { FactoryBot.create(:blog, title: "Bike Index Membership", info_kind: true) }
    it "renders" do
      get "/membership"
      expect(assigns(:blog)&.id).to eq blog.id
      expect(response.status).to eq(200)
      get "/info/bike-index-membership"
      expect(response).to redirect_to "/membership"
    end
  end

  describe "static pages" do
    pages = %w[about protect_your_bike serials resources security
      terms vendor_terms privacy lightspeed]
    context "no user" do
      pages.each do |page|
        context "#{page} with revised_layout enabled" do
          it "renders with revised_layout" do
            get "/#{page}"
            expect(response.status).to eq(200)
            expect(response).to render_template(page.to_sym)
            expect(response).to render_template("layouts/application")
          end
        end
      end
    end
    context "signed in user" do
      # Since we're rendering things, and these are important pages,
      # let's test with users as well
      include_context :request_spec_logged_in_as_user
      pages.each do |page|
        context "#{page} with revised_layout enabled" do
          it "renders with revised_layout" do
            get "/#{page}"
            expect(response.status).to eq(200)
            expect(response).to render_template(page.to_sym)
            expect(response).to render_template("layouts/application")
          end
        end
      end
    end

    describe "donate" do
      include_context :active_stripe_prices

      it "renders the donation forms with the active prices" do
        get "/donate?source=newsletter"
        expect(response.status).to eq(200)
        expect(response).to render_template("layouts/application")
        expect(response.body).to include("Fund the next recovery")
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="newsletter"/)
        expect(response.body).to include("Become a member — $15/month")
      end

      it "falls back to the utm_campaign for the source" do
        get "/donate?utm_source=email&utm_campaign=eoy26_d2c3&utm_content=btn1"
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="eoy26_d2c3"/)
        get "/donate?source=newsletter&utm_campaign=eoy26_d2c3"
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="newsletter"/)
      end

      context "signed in with a membership" do
        include_context :request_spec_logged_in_as_user
        before { FactoryBot.create(:membership, user: current_user) }

        it "links to the membership rather than offering a second one" do
          get "/donate"
          expect(response.status).to eq(200)
          expect(response.body).to include(edit_membership_path)
          expect(response.body).to_not include('action="/membership"')
        end
      end

      context "with a currency" do
        before do
          stripe_prices.each do |stripe_price|
            FactoryBot.create(:stripe_price, stripe_price.slice(:membership_level, :interval)
              .merge(currency_enum: "cad", amount_cents: stripe_price.amount_cents + 299))
          end
        end

        it "checks out in it, showing its monthly prices" do
          get "/donate?currency=cad"
          expect(response.body).to match(/name="currency"[^>]*value="cad"/)
          expect(response.body).to match(/name="payment\[currency\]"[^>]*value="CAD"/)
          expect(response.body).to include("Become a member — $17.99/month")
        end
      end

      context "with amount" do
        it "redirects to the payment page" do
          get "/donate?amount=120&source=newsletter"
          expect(response).to redirect_to new_payment_path(amount: 120, source: "newsletter")
          get "/donate?amount=120&utm_campaign=eoy26_d2c3"
          expect(response).to redirect_to new_payment_path(amount: 120, source: "eoy26_d2c3")
        end
      end
    end

    describe "donate/year-end-2026" do
      include_context :active_stripe_prices

      it "renders the year-end page outside the content wrapper, submitting the same forms as /donate" do
        get "/donate/year-end-2026"
        expect(response.status).to eq(200)
        expect(response.body).to include("Make a year-end gift to Bike Index")
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="eoy-2026"/)
        expect(response.body).to include('action="/payments"')
        expect(response.body).to_not include("sidebar-nav")
      end

      it "passes the email's source on and picks the recovered audience from it" do
        get "/donate/year-end-2026?source=eoy-2026-recovered"
        expect(response.body).to include("Your bike made it home")
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="eoy-2026-recovered"/)
      end

      it "falls back to the utm_campaign for the source" do
        get "/donate/year-end-2026?utm_source=email&utm_campaign=eoy26_d2c3&utm_content=btn1"
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="eoy26_d2c3"/)
      end

      it "falls back to the campaign's source for an array param" do
        get "/donate/year-end-2026?source[]=eoy-2026-recovered"
        expect(response.status).to eq(200)
        expect(response.body).to match(/name="payment\[referral_source\]"[^>]*value="eoy-2026"/)
      end

      it "is where /donate/year-end goes, with the email's params" do
        get "/donate/year-end?source=eoy-2026-recovered&initial_amount=500"
        expect(response).to redirect_to("/donate/year-end-2026?initial_amount=500&source=eoy-2026-recovered")
        expect(response.status).to eq(302)
      end

      it "redirects the underscored spelling, with the email's params" do
        get "/donate/year_end_2026?source=eoy-2026-recovered"
        expect(response).to redirect_to("/donate/year-end-2026?source=eoy-2026-recovered")
        expect(response.status).to eq(301)
      end
    end

    # serials is the one static page that links default_bike_search_path
    describe "serials search links" do
      let(:organization) { FactoryBot.create(:organization) }
      let(:current_user) { FactoryBot.create(:organization_user, organization:) }
      let(:search_hrefs) do
        get "/serials"
        Nokogiri::HTML(response.body).css("a.serial-search-screenshot").map { |link| link["href"] }
      end
      before { log_in(current_user) }

      it "sends them to their own registrations" do
        expect(search_hrefs).to eq([organization_registrations_path(organization_id: organization.to_param)])
      end

      context "law enforcement" do
        let(:organization) { FactoryBot.create(:organization, kind: "law_enforcement") }

        it "sends them to every registration" do
          expect(search_hrefs).to eq([search_registrations_path(stolenness: "all")])
        end
      end
    end

    %w[image_resources dev_and_design].each do |page|
      context page do
        it "redirects to resources" do
          get "/#{page}"
          expect(response).to redirect_to "/resources"
        end
      end
    end
  end

  describe "where" do
    let!(:organization1) { FactoryBot.create(:organization, :in_nyc, show_on_map: true) }
    let!(:organization2) { FactoryBot.create(:organization, :in_chicago, show_on_map: false) }
    let!(:organization3) { FactoryBot.create(:organization, :in_edmonton, show_on_map: true) }
    it "renders" do
      get "/where"
      expect(response.status).to eq(200)
      expect(response).to render_template(:where)
      expect(assigns(:organizations).pluck(:id)).to match_array([organization1.id, organization3.id])
    end

    it "doesn't query per location" do
      query_count = lambda do
        count = 0
        subscription = ActiveSupport::Notifications.subscribe("sql.active_record") { count += 1 }
        get "/where"
        count
      ensure
        ActiveSupport::Notifications.unsubscribe(subscription)
      end
      initial_count = query_count.call
      FactoryBot.create(:organization, :in_chicago, show_on_map: true)
      FactoryBot.create(:organization, :in_los_angeles, show_on_map: true)
      expect(query_count.call).to eq initial_count
      expect(response.body).to include("Illinois", "California", "Canada")
    end
  end

  describe "support_the_index and support_bike_index" do
    it "redirects support_the_index" do
      get "/support_the_index"
      expect(response).to redirect_to donate_path
    end
    it "keeps the params donate reads" do
      %w[/support_bike_index /support_the_index /support_the_bike_index].each do |path|
        get "#{path}?source=newsletter&utm_campaign=eoy26_d2c3&initial_amount=500&currency=cad&other=x"
        expect(response).to redirect_to donate_url(source: "newsletter", utm_campaign: "eoy26_d2c3", initial_amount: "500", currency: "cad")
      end
    end
    it "redirects support_the_index" do
      get "/support_bike_index"
      expect(response).to redirect_to donate_path
      get "/support_the_bike_index?amount="
      expect(response).to redirect_to donate_path
    end
    context "with amount param" do
      it "redirects to payments" do
        get "/support_bike_index?amount=12"
        expect(response).to redirect_to new_payment_path(amount: 12)
      end
    end
  end

  describe "why-donate" do
    let!(:blog) { FactoryBot.create(:blog, title: Blog.why_donate_slug) }
    it "redirects to donate" do
      get "/why-donate"
      expect(response).to redirect_to("/donate")
      get "/why_donate"
      expect(response).to redirect_to("/why-donate")
      get "/info/#{blog.title_slug}"
      expect(response).to redirect_to("/donate")
    end
  end

  describe "store" do
    let!(:blog) { FactoryBot.create(:blog, title: Blog.store_slug) }
    it "redirects to the shop" do
      get "/info/#{blog.title_slug}"
      expect(response).to redirect_to("/shop")
    end
  end

  describe "user with stolen info" do
    include_context :request_spec_logged_in_as_user
    before do
      current_user.update_column :alert_slugs, ["theft_alert_without_photo"]
    end
    it "renders with show alert" do
      get "/lightspeed"
      expect(response.code).to eq("200")
      expect(response).to render_template("lightspeed")
      expect(flash).to_not be_present
      expect(assigns(:show_general_alert)).to be_truthy
      # Signing up comes back through the signup's own return_to, not a sign-in's
      expect(response.body).to include new_organization_signup_path(return_to: lightspeed_interface_path)
      expect(session[:return_to]).to be_blank
    end
    context "donate" do
      include_context :active_stripe_prices

      it "renders without show alert" do
        get "/donate"
        expect(response.code).to eq("200")
        expect(flash).to_not be_present
        expect(assigns(:show_general_alert)).to be_falsey
      end
    end
  end

  describe "current_tsv" do
    it "redirects to how_not_to_buy_stolen PDF" do
      get "/how_not_to_buy_stolen"
      expect(response).to redirect_to InfoController::DONT_BUY_STOLEN_URL
    end
  end

  context "primary_activities" do
    it "gets a csv" do
      get "/primary_activities.csv"
      expect(response.status).to eq(200)
      expect(response.content_type).to match("text/csv")
    end
  end

  context "wheel_sizes" do
    let!(:wheel_size) { FactoryBot.create(:wheel_size, name: "7 x 1.5in", iso_bsd: 102, priority: :rare, description: "7 x 1.5in (178 x 38) solid wheel (Rare)") }

    it "gets a csv" do
      get "/wheel_sizes.csv"
      expect(response.status).to eq(200)
      expect(response.content_type).to match("text/csv")
      expect(response.body).to eq "name,iso_bsd,priority,description\n7 x 1.5in,102,rare,7 x 1.5in (178 x 38) solid wheel (Rare)\n"
    end
  end
end
