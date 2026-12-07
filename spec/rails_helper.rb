# simplecov must be required before anything else
if ENV["COVERAGE"] == "true"
  require "simplecov"
  require "simplecov_json_formatter"
  SimpleCov.start("rails") do
    add_filter "/spec/"
    add_filter "/config/"
    add_filter "/vendor/"

    add_group "Serializers", "app/serializers"
    add_group "Services", "app/services"
  end

  Rails.application.eager_load! if defined?(Rails)
end

# Assign here because only one .env file
ENV["BASE_URL"] = "http://test.host"
# Set before config/boot so bin/env picks the test Redis database
ENV["RAILS_ENV"] ||= "test"
ENV["SKIP_MEMOIZE_STATIC_MODEL_RECORDS"] = "true"
ENV["RACK_ATTACK_MAX_LIMIT"] ||= "12"
ENV["RACK_ATTACK_API_MAX_LIMIT"] ||= "15"
# Production's hourly budget can't be driven to 429 under RACK_ATTACK_MAX_LIMIT above
ENV["RACK_ATTACK_REGISTER_DIRECT_UPLOAD_LIMIT"] ||= "5"
require "spec_helper"
# Load functionable patch before Rails boot so all Functionable modules get permissive test hooks
require File.expand_path("../../config/boot", __FILE__)
require "functionable"
require_relative "support/functionable"
require File.expand_path("../../config/environment", __FILE__)
require "rspec/rails"
require "paper_trail/frameworks/rspec"

require "view_component/test_helpers"
require "view_component/system_test_helpers"

ActiveRecord::Migration.maintain_test_schema!

# Requires supporting ruby files with custom matchers and macros, etc,
# in spec/support/ and its subdirectories.
Dir[Rails.root.join("spec", "support", "**", "*.rb")].sort.each { |f| require f }

# If on GitHub actions, enable knapsack pro to optimize test splitting
if ENV["GITHUB_ACTIONS"] == "true"
  require "knapsack_pro"

  KnapsackPro::Adapters::RSpecAdapter.bind
end

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.render_views

  # include translation / localization methods
  config.include AbstractController::Translation

  # Add our request spec helpers
  config.include RequestSpecHelpers, type: :request
  config.include JsonHelpers, type: :request
  config.include HtmlContentHelpers, type: :request
  config.include StripeHelpers, type: :request
  config.include StripeHelpers, type: :service

  # Set default geocoder location
  config.include_context :geocoder_default_location

  # View components
  config.include ViewComponent::TestHelpers, type: :component
  config.include ViewComponent::SystemTestHelpers, type: :component
  config.include Capybara::RSpecMatchers, type: :component
  config.include HtmlContentHelpers, type: :component
  # Whatever Capybara has settled on: the default :playwright, or the `driver:`
  # metadata an example overrides it with. Without this, untagged `type: :system`
  # specs fall back to Rails' default :selenium driver, which no longer loads.
  config.before(:each, type: :system) { driven_by(Capybara.current_driver) }
  # Specs that assign Time.zone mid-example would otherwise leak it into later ones
  config.after(:each) { Time.zone = Time.zone_default }
end

require "vcr"
VCR.configure do |config|
  config.cassette_library_dir = "spec/vcr_cassettes"
  config.allow_http_connections_when_no_cassette = false
  config.hook_into :webmock
  config.configure_rspec_metadata!

  config.default_cassette_options = {
    record: :new_episodes,
    match_requests_on: [:method, :host, :path]
  }
  config.ignore_hosts("127.0.0.1", "0.0.0.0", "localhost") # for capybara's app server

  %w[CLOUDFLARE_TOKEN EXCHANGE_RATE_API_KEY FACEBOOK_AD_TOKEN GOOGLE_GEOCODER MAILCHIMP_KEY
    MAXMIND_KEY R2_TEST_ACCESS_KEY R2_TEST_ACCESS_KEY_SECRET R2_TEST_ENDPOINT SENDGRID_EMAIL_VALIDATION_KEY
    LOGO_API_TOKEN STRAVA_KEY STRAVA_SECRET STRAVA_TEST_ACCESS_TOKEN CLOUDFLARE_TURNSTILE_SECRET_KEY
    STRAVA_TEST_REFRESH_TOKEN].each do |key|
    config.filter_sensitive_data("<#{key}>") { ENV[key] }
  end

  # aws-sdk addresses R2 virtual-host style (bucket.<account>.r2...), so the endpoint never appears
  # verbatim - filtering the host keeps the account id out, and VCR swaps it back on playback
  config.filter_sensitive_data("<R2_TEST_HOST>") { URI.parse(ENV["R2_TEST_ENDPOINT"]).host if ENV["R2_TEST_ENDPOINT"].present? }

  config.before_record do |i|
    i.response.headers.delete("Set-Cookie")
    i.request.headers.delete("Authorization")
    i.request.headers.delete("X-Stripe-Client-User-Agent")
  end
end

# CarrierWave's SSRF filter resolves the host over real DNS, which VCR can't intercept,
# and a slow lookup fails a remote_*_url download silently
CarrierWave.configure { |config| config.skip_ssrf_protection = true }

# retry flaky specs on CI
if ENV["RETRY_FLAKY"]
  require "rspec/retry"

  RSpec.configure do |config|
    # configure retry
    config.verbose_retry = true # show retry status in spec process

    config.around(:each) do |ex|
      if ex.metadata[:flaky]
        # `flaky: true` retries twice; `flaky: <n>` overrides for examples whose
        # harness race (eg WebDriver back/forward) occasionally outlasts two tries.
        retries = ex.metadata[:flaky].is_a?(Integer) ? ex.metadata[:flaky] : 2
        ex.run_with_retry retry: retries
      else
        ex.run
      end
    end
  end
end

require "rspec-sidekiq"
RSpec::Sidekiq.configure do |config|
  config.warn_when_jobs_not_processed_by_sidekiq = false
end

require "database_cleaner"
# DB Cleaner metadata tags
# ========================
#
# Use the following RSpec metadata tags to tweak how the database is reset
# between tests.
#
# * `strategy: :transaction` (default)
#
# Fastest. Performs queries in a transaction and rolls back at the end of the
# test. A sensible default. The tag can be omitted.
#
# * `strategy: :deletion`
#
# Slower, but comparable in speed to :transaction for small data sets.
# Useful for testing `after_commit` callbacks.
# Does not re-create tables or indexes.
#
# * `strategy: :truncation`
#
# Slowest. Fixed-time regardless of the amount of data (hence cost-effective
# only for large or complicated data setups). Runtime grows with the number of
# tables, indexes, complexity of the db overall.
#
# * `:context_state`
#
# To skip example-wise cleaning (e.g., to share large setup between examples).
# Use sparingly.
#
# ```
# before(:all) { ... }
#
# describe "test 1", :context_state do ...
#
# describe "test 2", :context_state do ...
# ```
#
# * `:js`
#
# For acceptance / system tests (Capybara/Cucumber/Rails 5 system tests) with a
# JS driver. Enables the deletion strategy: ~25ms an example against truncation's
# ~135ms, since a browser example leaves only a few rows behind.
#
class DirtyDatabaseError < RuntimeError
  def initialize(meta)
    super("#{meta[:full_description]}\n\t#{meta[:location]}")
  end
end

RSpec.configure do |config|
  config.before(:suite) do
    DatabaseCleaner.clean_with(:deletion)
    # DatabaseCleaner only reaches the primary database, and CI seeds shard 0's before the suite
    PaperTrail::Version.delete_all
  end

  config.before(:all, :context_state) do
    DatabaseCleaner.strategy = :truncation
    DatabaseCleaner.start
  end

  config.before(:each) do |example|
    next if example.metadata[:context_state]

    strategy =
      example.metadata[:strategy] ||
      (example.metadata[:js] ? :deletion : :transaction)

    DatabaseCleaner.strategy = strategy
    DatabaseCleaner.start
  end

  # append_after, so it runs behind Capybara.reset_sessions! - which waits out the requests still
  # in flight - rather than truncating under them
  config.append_after(:each) do |example|
    next if example.metadata[:context_state]

    DatabaseCleaner.clean

    # For debugging:
    # if ModelName.count > 0
    #   raise DirtyDatabaseError.new(example.metadata)
    # end
  end

  config.after(:all, :context_state) do
    DatabaseCleaner.clean
  end
end

# CarrierWave Settings
# ====================
RSpec.configure do |config|
  config.before(:all) do
    FileUtils.mkdir_p(ApplicationUploader.cache_dir)
  end

  config.after(:all) do
    FileUtils.rm_rf(ApplicationUploader.cache_dir)
    FileUtils.mkdir_p(ApplicationUploader.cache_dir)
  end

  config.after(:suite) { FileUtils.rm_rf(ApplicationUploader.root) }
end

CarrierWave.configure do |config|
  test_uploads = "test_uploads#{ENV["TEST_ENV_NUMBER"]}"
  config.cache_dir = Rails.root.join("tmp", "cache", "carrierwave#{ENV["TEST_ENV_NUMBER"]}")
  # store_dir keys on the record id, and each parallel worker hands out the same ids from its
  # own database — one shared root has a worker asserting against another's file, and leaves
  # every run's files for the next one. The segment goes on asset_host rather than base_path,
  # which CarrierWave only reads when asset_host is blank, so the url still resolves to the file.
  config.root = Rails.root.join("public", test_uploads)
  config.asset_host = "#{ENV["BASE_URL"]}/#{test_uploads}"
  config.enable_processing = false
end

# Override capybara methods to support tailwind selectors
# Original methods defined in 'lib/capybara/rspec/matchers.rb'
#
# This is necessary because colons need to be escaped for these matchers (i.e. tw\:p-6)
#
module Capybara
  module RSpecMatchers
    def have_selector(*args, **, &)
      args = args.map { |a| a.is_a?(String) ? escape_colon_classes(a) : a }
      Matchers::HaveSelector.new(*args, **, &)
    end

    def have_css(expr, **, &)
      Matchers::HaveSelector.new(:css, escape_colon_classes(expr), **, &)
    end

    private

    # Automatically escape colons in tailwind class selectors (e.g. .tw\:p-6)
    # Only escapes colons that appear within class selectors, preserving
    # pseudo-selectors like :hover, :focus, :disabled, :not(), etc.
    def escape_colon_classes(expr)
      expr.gsub(/(\.\w+):/) { "#{$1}\\:" }
    end
  end
end
