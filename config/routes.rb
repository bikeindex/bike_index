# frozen_string_literal: true

require "sidekiq/web"

Rails.application.routes.draw do
  # Liveness endpoint (200 if the app boots). Used by the review-app kamal-proxy health check
  get "up", to: "rails/health#show", as: :rails_health_check
  get "up/bikebook", to: "bikebook#up"

  mount Sidekiq::Web => "/sidekiq", :constraints => AuthRestriction::Developer
  mount PgHero::Engine, at: "/pghero", constraints: AuthRestriction::Developer
  # letter_opener_web inbox — the gem's Bundler group (:development, :sandbox)
  # decides where it's mounted. Unrestricted — sandbox runs seeded data with no PII.
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if defined?(LetterOpenerWeb)

  use_doorkeeper do
    controllers applications: "oauth/applications"
    controllers authorizations: "oauth/authorizations"
    controllers authorized_applications: "oauth/authorized_applications"
  end

  get "/shop", to: "shop#index", as: :shop
  get "/store", to: redirect(path: "/shop")
  get "/discuss", to: redirect("https://discuss.bikeindex.org"), as: :discuss
  get "discourse_authentication", to: "discourse_authentication#index"

  # Before resources :organizations, whose show would take "signup" as an id
  resource :organization_signup, only: %i[new create show update], path: "organizations/signup",
    controller: :organization_signup do
    get :confirm
    post :confirm_email
    post :resend
  end

  resources :organizations, only: :new do
    member do
      get :embed
      get :embed_extended, as: :embed_extended
      get :embed_create_success
    end
  end

  root to: "welcome#index"

  get "/user_root_url_redirect", to: "welcome#user_root_url_redirect", as: :user_root_url_redirect

  LandingPageOrganizations::SLUGS.each do |slug|
    get slug, to: "landing_pages#show", organization_id: slug
  end

  %w[ambassadors_current ambassadors_how_to ascend bike_shop_packages for_bike_shops
    for_community_groups for_cities for_law_enforcement for_schools].each { get it, controller: "landing_pages", action: it }
  %w[donate support_bike_index support_the_index support_the_bike_index primary_activities
    protect_your_bike serials about where vendor_terms resources privacy terms security
    how_not_to_buy_stolen lightspeed membership wheel_sizes].each { get it, controller: "info", action: it }
  get "recovery_stories", to: "welcome#recovery_stories", as: :recovery_stories
  get "donate/year-end-2026", to: "info#donate_year_end", as: :donate_year_end
  get "donate/year-end", to: redirect(path: "/donate/year-end-2026", status: 302) # a later year's campaign takes it over
  get "ebike-rules", to: "ebike_rules#show", as: :ebike_rules
  get "ebike-rules/:country(/:region)", to: "ebike_rules#show", as: :ebike_rules_place, constraints: {country: /[a-z]{2}/i, region: /[a-z0-9]{1,3}/i}
  get "e-bike-rules(/*rest)", to: redirect { |_, request| request.fullpath.sub("/e-bike-rules", "/ebike-rules") }
  get "identify", to: "identify#show", as: :identify
  get "identify/check", to: "identify#check", as: :identify_check
  get "identify/result", to: "identify#result", as: :identify_result
  get "identify/scanned/:scanned_id", to: "identify#scanned", as: :identify_scanned
  post "identify/registry", to: "identify#registry", as: :identify_registry
  post "identify/bikebook", to: "identify#bikebook", as: :identify_bikebook
  get "marketplace/how-it-works", to: "marketplace#how_it_works", as: :marketplace_how_it_works
  get "ascend/setup", to: "landing_pages#ascend_setup", as: :ascend_setup
  get "theft-rings", to: "stolen_bike_listings#index" # Temporary, may switch to being an info post

  %w[stolen_bikes roadmap spokecard how_it_works image_resources dev_and_design].each { get it, to: redirect(path: "/resources") }
  {"for_advocacy" => "/for_community_groups", "for_shops" => "/for_bike_shops", "ambassadors" => "/ambassadors_how_to",
   "lightspeed_integration" => "/lightspeed", "why-donate" => "/donate", "theft-ring" => "/theft-rings"}
    .each { |path, target| get path, to: redirect(path: target) }
  get "ucmerced", to: redirect("/register/new?organization_id=uc-merced")
  get "ambassadors/new", to: redirect("https://docs.google.com/forms/d/e/1FAIpQLSenRXqarY4KFNw1AQ3u5iHwIaaIpgy6cb1sD3YTSQiR0ICeCQ/viewform"), as: :new_ambassador

  %w[update_browser choose_registration goodbye bike_creation_graph].freeze.each do |page|
    get page, controller: "welcome", action: page
  end

  get "bikebook", to: "bikebook#show"
  get "bikebook_schemas", to: "bikebook#schema_viewer"
  # before the glob below, which would take it for a model
  get "bikebook/license", to: "bikebook#license", as: :bikebook_license
  post "bikebook/correction", to: "bikebook#correction"
  post "bikebook/published", to: "bikebook#published"
  get "bikebook/*vehicle_model", to: "bikebook#vehicle", format: false
  get "bikebook_schemas/*id", to: "bikebook#schema", format: false
  get ":spelling(/*rest)", to: redirect { |params, request| request.fullpath.sub(params[:spelling], "bikebook") },
    constraints: {spelling: /bike[-_]?book/i}, format: false
  # a catalog model's own id, its manufacturer, year and model
  get "m/*vehicle_model", to: "bikebook#vehicle", format: false, constraints: {vehicle_model: %r{[a-z0-9-]+/\d{4}/[a-z0-9-]+(?:@[A-Z]+)?}}
  # an e-vehicle classification's id, whose card the page shows
  get "evc/*classification", to: redirect(status: 302) { |params, _request| "/bikebook?classifications=evc/#{params[:classification]}" },
    format: false, constraints: {classification: %r{[a-z0-9-]+(/[a-z0-9-]+)*}}
  if Integrations::Bikebook::Catalog::LOCAL_DIRECTORY
    mount Rack::Files.new(Integrations::Bikebook::Catalog::LOCAL_DIRECTORY) => Integrations::Bikebook::Catalog::LOCAL_PATH
  end

  resource :session, only: %i[new create destroy] do
    collection do
      get :magic_link
      get :magic_link_sent
      post :sign_in_with_magic_link
      post :create_magic_link
      match :identify, via: %i[get post]
    end
  end
  get "logout", to: "sessions#destroy"

  # Organization SAML SSO (Service Provider). Metadata is public for IdP onboarding;
  # init begins SP-initiated login, callback is the Assertion Consumer Service.
  # Every path here is a string an IdP has registered - `/metadata` is our entityID - so an
  # extension has to 404 rather than reach the same action under a second name
  scope format: false do
    get "/sso/:org_slug/metadata", to: "saml#metadata", as: :saml_metadata
    get "/sso/:org_slug/sp.crt", to: "saml#certificate", as: :saml_certificate
    get "/sso/:org_slug/init", to: "saml#init", as: :saml_init
    get "/sso/:org_slug/test", to: "saml#test", as: :saml_test
    post "/sso/:org_slug/test_start", to: "saml#test_start", as: :saml_test_start
    post "/sso/:org_slug/callback", to: "saml#callback", as: :saml_callback
  end

  resources :payments, only: %i[new create] do
    collection { get :success }
  end
  get "/.well-known/apple-developer-merchantid-domain-association", to: "payments#apple_verification"
  resource :membership, only: %i[new create edit] do
    collection { get :success }
  end

  resources :webhooks, only: [] do
    collection do
      post :stripe
      get :strava
      post :strava
    end
  end

  resources :documentation, only: %i[index] do
    collection do
      get :api_v1
      get :api_v2
      get :api_v3
      get :o2c
      get :authorize
    end
  end

  resources :ownerships, only: %i[show] do
    resource :user_email, only: %i[new create], controller: "ownerships/user_emails"
  end
  resources :sales, only: %i[new create]

  resources :stolen_notifications, only: %i[create new]

  resources :feedbacks, only: %i[index create]
  post "csp_reports", to: "csp_reports#create"
  get "lightspeed_interface", to: "organizations#lightspeed_interface"
  get "help", to: "feedbacks#index"
  get "feedbacks/new", to: redirect("/help")
  %w[support contact contact_us].each { |p| get p, to: redirect("/help") }

  resources :users, only: %i[new create show update] do
    collection do
      get "please_confirm_email"
      post "resend_confirmation_email"
      # The emailed link is a GET, which renders the interstitial that posts here
      match "confirm", via: %i[get post]
      # Replacing
      get :request_password_reset_form
      post :send_password_reset_email
      get :update_password_form_with_reset_token
      post :update_password_with_reset_token
    end
    member do
      get "unsubscribe"
      # A client without one-click opens the POST target in a browser; that GET gets the interstitial
      get "unsubscribe_update", to: "users#unsubscribe", as: nil
      post "unsubscribe_update"
    end
  end
  resource :my_account, only: %i[show update destroy] do
    resources :messages, only: %i[index show create], controller: "my_accounts/messages"
    resource :membership, only: %i[show], controller: "my_accounts/memberships"
    resources :marketplace_listings, only: %i[update], controller: "my_accounts/marketplace_listings"
    resources :organization_roles, only: %i[update destroy], controller: "my_accounts/organization_roles"
    resources :pos_registration_matches, only: %i[show update], controller: "my_accounts/pos_registration_matches"
  end
  get "my_account/edit(/:edit_template)", to: "my_accounts#edit", as: :edit_my_account

  # Strava integration
  resource :strava_integration, only: [:new, :destroy] do
    get :callback, on: :member
    get :sync_status, on: :member
  end
  # Legacy - there are places where user_home existed in emails, etc, so keep this
  get "user_home", to: redirect("/my_account")
  get :accept_vendor_terms, to: "users#accept_vendor_terms"
  get :accept_terms, to: "users#accept_terms"
  resources :user_alerts, only: %i[update]
  resources :user_embeds, only: [:show]
  resources :user_phones, only: %i[update destroy]
  resources :user_emails, only: [:destroy] do
    member do
      post "resend_confirmation"
      # The emailed link is a GET, which renders the interstitial that posts here
      match "confirm", via: %i[get post]
      post "make_primary"
    end
  end
  resources :news, only: %i[show index]
  resources :blogs, only: %i[show index]
  get "blog", to: redirect("/news")

  resources :public_images, only: %i[create show edit update destroy] do
    collection do
      post :order
    end
    member { post :is_private }
  end

  # Short_id forms the resources :id segment can't match (prefix + slash, dots).
  # Before resources so it wins for "r/..." paths; its constraint leaves plain ids alone.
  get "registrations/*id", to: "registrations#show", constraints: {id: /r\W.*/i}, format: false
  resources :registrations, only: %i[new create show edit] do
    collection { get :embed }
    member { post :update_legacy_view }
  end

  # Redesigned registration flow: quick start, then complete on-site or via email.
  # new makes an empty registration and redirects into show, which renders
  # ?step=1|2|report|3…|review|finished (and handles the emailed confirmation link)
  resource :register, only: %i[new create show update], controller: :register do
    get :embed
    get :landing
    patch :report
    patch :acknowledge
    # The emailed confirmation link, and the form it posts itself to
    get :confirm
    post :confirm_email
  end

  # Registration photos - the /register flow's and the embed forms' - upload before
  # there's a session, so they get their own endpoint
  post "/register/direct_uploads" => "register/direct_uploads#create", :as => :register_direct_uploads
  # After the resource above, so its named actions aren't taken for slugs
  get "register/:organization_id", to: "register/organizations#show", as: :register_organization

  # Shadows ActiveStorage's own route (drawn last, so this wins) so the stock controller, which
  # checks nothing, isn't reachable. Deliberately unnamed - rails_direct_uploads_path still
  # resolves here, now to the signed-in-only controller.
  post "/rails/active_storage/direct_uploads" => "direct_uploads#create"

  namespace :search do
    get "/", to: redirect("/search/registrations")
    # Autocomplete + selection chips for the search query items combobox
    get "combobox/options", to: "combobox#options", as: :combobox_options
    post "combobox/chips", to: "combobox#chips", as: :combobox_chips
    # Autocomplete for the manufacturer combobox (UI::Forms::ComboboxManufacturer)
    get "combobox/manufacturers", to: "combobox#manufacturers", as: :combobox_manufacturers
    resources :registrations, only: %i[index] do
      collection do
        get :similar_serials
        get :serials_containing
      end
    end
    get "/marketplace", to: "marketplace#index", as: :marketplace
    resources :marketplace, only: [] do
      collection { get :counts }
    end
    get "/bikebook", to: "bikebook#index", as: :bikebook
  end

  # Short_id forms the resources :id segment can't match; before resources, as with registrations above
  get "bikes/*id", to: "bikes#show", constraints: {id: /r\W.*/i}, format: false
  resources :bikes, except: %i[index edit] do
    collection { get :scanned }
    member do
      get :spokecard
      get :scanned
      get :pdf
      put :resolve_token
    end
    resource :recovery, only: %i[edit update], controller: "bikes/recovery"
    resource :theft_alert, only: %i[new create show], controller: "bikes/theft_alerts"
  end
  get "bikes/:id/edit(/:edit_template)", to: "bikes/edits#show", as: :edit_bike
  get "bikes/scanned/:scanned_id", to: "bikes#scanned"
  get "stickers/:scanned_id", to: "bikes#scanned"
  # Short sticker URL (BikeSticker short_id): /s/<code> redirects to the canonical scanned path
  get "s/:scanned_id", to: redirect { |params, request|
    ["/bikes/scanned/#{params[:scanned_id]}", request.query_string.presence].compact.join("?")
  }

  resources :bike_versions, except: [:edit]
  get "bike_versions/:id/edit(/:edit_template)", to: "bike_versions/edits#show", as: :edit_bike_version

  resources :bike_stickers, only: [:update]
  resources :locks, except: %i[show index]
  resources :impound_claims, only: [:create, :update]
  resources :review_impound_claims, only: [:show, :update]

  namespace :admin do
    root to: "dashboard#index", as: :root
    resources :ambassador_tasks, except: :show
    resources :ambassador_task_assignments, only: %i[index]
    resources :exchange_rates, only: %i[index new create edit update destroy]

    resources :external_registry_bikes, only: %i[index show]
    resources :external_registry_credentials, only: %i[index new create edit update] do
      member do
        put :reset
      end
    end

    get "bikes/duplicates", to: redirect("/admin/duplicate_bikes?search_view=segments")
    resources :bikes do
      collection do
        put :ignore_duplicate_toggle
        get :missing_manufacturer
        post :update_manufacturers
        put :unrecover
        # Selection chips for the organizations combobox on the edit form
        post :organization_chips
      end
      member do
        get :get_destroy
        put :undelete
      end
    end
    resources :duplicate_bikes, only: %i[index show]
    resources :pos_registration_matches, only: %i[index]
    get "credibility_badges", to: "dashboard#credibility_badges"
    get "maintenance", to: "dashboard#maintenance"
    get "scheduled_jobs", to: "dashboard#scheduled_jobs"
    get "autocomplete_status", to: "dashboard#autocomplete_status"
    put "update_tsv_blocklist", to: "dashboard#update_tsv_blocklist"
    get "tsvs", to: "dashboard#tsvs"
    get "bust_z_cache", to: "dashboard#bust_z_cache"
    get "destroy_example_bikes", to: "dashboard#destroy_example_bikes"
    get "ip_location", to: "dashboard#ip_location"
    resources :ads,
      :bulk_imports,
      :content_tags,
      :ctypes,
      :email_domains,
      :impound_claims,
      :impound_records,
      :mail_snippets,
      :mailchimp_values,
      :memberships,
      :organization_roles,
      :organization_features,
      :paints,
      :payments,
      :recovery_displays,
      :superuser_abilities,
      :theft_alerts,
      :primary_activities

    %i[
      bike_sticker_updates cycle_types email_bans exports graduated_notifications invoices logged_searches
      mailchimp_data model_attestations model_audits
      notifications organization_landing_pages organization_messages organization_statuses paper_trail_versions
      parking_notifications public_images
      strava_activities strava_gears strava_requests
      stripe_prices stripe_subscriptions user_alerts user_bans user_events user_registration_organizations
    ].each { resources it, only: %i[index] }

    %i[
      b_params bike_organization_notes bike_versions feedbacks marketplace_listings marketplace_messages sales strava_integrations
    ].each { resources it, only: %i[index show] }

    resources :bike_stickers do
      collection { get :reassign }
    end

    resources :theft_alert_plans, only: %i[index edit update new create]

    resources :education_courses, only: %i[index create show edit update destroy] do
      member { get :preview }
      resources :pages, only: %i[new create], controller: "education_course_pages"
    end
    resources :education_course_pages, only: %i[edit update destroy]
    resources :education_course_acknowledgments, only: %i[index]

    resources :bug_reports, only: %i[index show update] do
      collection do
        post :assign_tags
        post :email
        # Selection chips for the tags combobox on the show page
        post :tag_chips
      end
    end

    resources :organizations do
      # Selection chips for the features filter combobox on the index
      post :feature_chips, on: :collection

      resources :custom_layouts, only: %i[index edit update], controller: "organizations/custom_layouts"
      resources :invoices, controller: "organizations/invoices"
    end
    get "recover_organization", to: "organizations#recover"

    resources :stolen_bikes do
      member { post :approve }
      collection { patch :bulk_update }
    end
    resources :customer_contacts, only: %i[create show]
    resources :recoveries do
      collection { patch :bulk_update }
    end
    resources :stolen_notifications do
      member { get :resend }
    end
    resources :graphs, only: [:index] do
      collection do
        get :tables
        get :variable
        get :logged_searches
        get :bikes_table
      end
    end
    resources :ownerships, only: %i[show edit update index]
    resources :social_posts
    resources :social_accounts, except: %i[new] do
      member { get :check_credentials }
    end

    get "blog", to: redirect("/news")
    resources :news do
      collection do
        get :listicle_image_edit
        # Selection chips for the tags combobox on the edit form
        post :content_tag_chips
      end
    end
    resources :manufacturers do
      collection { post :import }
    end
    resources :users, only: %i[index show edit update destroy]

    mount Flipper::UI.app(Flipper) => "/feature_flags",
      :constraints => AuthRestriction::Superuser,
      :as => :feature_flags
  end

  namespace :api, defaults: {format: "json"} do
    get "/", to: redirect("/documentation")
    namespace :v1 do
      resources :bikes, only: %i[index show create] do
        collection do
          get :search_tags
          get :close_serials
          get :stolen_ids
        end
      end
      resources :stolen_locking_response_suggestions, only: %i[index]
      resources :cycle_types, only: %i[index]
      resources :wheel_sizes, only: %i[index]
      resources :component_types, only: %i[index]
      resources :colors, only: %i[index]
      resources :handlebar_types, only: %i[index]
      resources :frame_materials, only: %i[index]
      resources :manufacturers, only: %i[index show]
      resources :notifications, only: %i[create]
      resources :organizations, only: %i[show update]
      resources :users do
        collection do
          get :current
          post :request_serial_update
          post :send_request
        end
      end
      get "not_found", to: "api_v1#not_found"
      get "*a", to: "api_v1#not_found"
    end
    resources :autocomplete, only: %i[index]
    resources :strava_proxy, only: %i[create]
    resources :admin_data, only: [] do
      collection do
        get :sidekiq
        get :pghero
      end
    end
  end
  mount API::Base => "/api"

  resources :stolen, only: %i[index show] do
    collection do
      get "current_tsv"
      get "current_tsv_rapid"
    end
  end

  resources :manufacturers, only: %i[index] do
    collection { get "tsv" } # TODO: can we delete this?
  end
  get "manufacturers_tsv", to: "manufacturers#tsv" # TODO: can we delete this?

  resources :components, only: %i[index]

  resources :stolen_bike_listings, only: %i[index]

  get "/info/how-to-get-your-stolen-bike-back", controller: "info", action: "show", id: "how-to-get-your-stolen-bike-back", as: :get_your_stolen_bike_back
  resources :info, only: %i[show]

  get "strava_search", to: "strava_search#index"
  post "strava_search/token", to: "strava_search#create_token", as: :strava_search_token

  get "reverse_geocode", to: "reverse_geocode#index", defaults: {format: "json"}

  mount Lookbook::Engine, at: "/lookbook"

  get "/400", to: "errors#bad_request", via: :all
  get "/401", to: "errors#unauthorized", via: :all
  get "/404", to: "errors#not_found", via: :all
  get "/422", to: "errors#unprocessable_entity", via: :all
  get "/500", to: "errors#server_error", via: :all

  # No actions are defined here, this `resources` declaration
  # prepends a :organization_id/ to every nested URL.
  # Down here so that it doesn't override any other routes
  resources :organizations, only: [], path: "o", module: "organized" do
    get "/", to: "dashboard#root", as: :root
    resources :dashboard, only: %i[index]
    get "landing", to: "manages#landing", as: :landing
    resources :registrations, only: %i[index new] do
      collection do
        get :multi_search
        get :multi_search_response
        get :settings
        post :switches
      end
    end
    resources :recoveries, only: %i[index]
    resources :bikes, only: %i[new create show update] do
      collection do
        get :incompletes
        get :new_iframe
      end
      member do
        post :resend_incomplete_email
        get :out_of_organization_phone
      end
    end
    resources :model_audits, only: %i[index create show]
    resources :education_course_acknowledgments, only: %i[index]
    resources :exports, except: %i[edit]
    resources :bulk_imports, only: %i[index show new create]
    resources :emails, only: %i[index show edit update]
    resources :parking_notifications
    resources :graduated_notifications, only: %w[index show]
    resources :organization_messages, only: %i[create]
    resources :impound_records, only: %i[index show update]
    resources :impound_claims, only: %i[index show update]
    resources :stickers, only: %i[index show edit update]
    resource :hot_sheet, only: %i[show edit update]
    resource :ambassador_dashboard, only: %i[show] do
      collection do
        get :resources
        get :getting_started
      end
    end
    resources :ambassador_task_assignments, only: %i[update]
    resource :info, only: %i[show], controller: :info

    # Organized Admin resources (below here controllers should inherit Organized::AdminController)
    resource :manage, only: %i[show update destroy] do
      collection do
        get :locations
      end
    end
    resource :manage_impounding
    resources :users, except: %i[show]
    resources :education_courses, only: %i[index create show edit update destroy] do
      resources :pages, only: %i[new create], controller: "education_course_pages"
    end
    resources :education_course_pages, only: %i[edit update destroy]
  end

  # This is the public organizations section
  resources :organization, only: [], path: "", module: "org_public" do
    resources :impounded_bikes, only: %i[index]
  end

  # old search URLs to new search URLs
  get "/bikes", to: redirect("search/registrations")
  get "/marketplace", to: redirect("search/marketplace")

  # Short bike URLs: /r/<short_id> (and /R/...). The whole path is passed through
  # so ShortId#decode strips the "r/" prefix itself, even when the body starts with "r".
  get "*id", to: "registrations#show", constraints: {id: %r{[rR]/.*}}, format: false
  # Short bike_version URLs: /v/<short_id> (and /V/...)
  get "*id", to: "bike_versions#show", constraints: {id: %r{[vV]/.*}}, format: false
  # Short marketplace_listing URLs: /f/<short_id> (and /F/...)
  get "*id", to: "marketplace_listings#show", constraints: {id: %r{[fF]/.*}}, format: false

  # /for-bike-shops and /ebike_rules answer too, redirecting to the spelling routed above
  get "*path", to: redirect { |_, request| PathSpellingRedirect.location(request) }, constraints: PathSpellingRedirect, format: false

  get "*unmatched_route", to: "errors#not_found" if Rails.env.production? || Rails.env.sandbox? # Handle 404s with lograge
end
