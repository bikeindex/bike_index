# frozen_string_literal: true

class BikebookController < ApplicationController
  PUBLISHED_TOKEN = ENV["BIKEBOOK_PUBLISHED_TOKEN"].freeze

  before_action :authenticate_user, only: :correction
  skip_before_action :verify_authenticity_token, only: :published

  def show
    entries = Integrations::Bikebook::Catalog.vehicle_entries(params[:vehicle_models])
    model = Integrations::Bikebook::Catalog.vehicle_id(entries.first) if entries.one?
    return render_vehicle(model) if model&.match?(Integrations::Bikebook::Catalog::MODEL_ID)

    # comparisons and searches, whose models each have their own page
    response.headers["X-Robots-Tag"] = "noindex, follow" if request.query_parameters.present?
    render_page
  end

  def license
    @page_title = "Bike Book license and attribution | Bike Index"
    @page_description = "Bike Book data is open under CC BY-SA 4.0. Here's how to use it and how to credit Bike Index."
    @page_url = "https://bikeindex.org/bikebook/license"
  end

  def schema_viewer
    viewer = Integrations::Bikebook::Catalog.schema_viewer
    document = viewer&.dig("documents", params[:document]) ? params[:document] : "vehicle_model"
    @page_title = "Bike Book schemas | Bike Index"
    render Pages::Bikebook::SchemaViewer::Component.new(viewer:, document:, open: params[:open].to_s.split(","),
      by_count: params[:by_count].to_s.split(",")), status: viewer ? :ok : :service_unavailable
  end

  def schema
    record = begin
      Integrations::Bikebook::RepositoryRecord.record(params[:id]) || raise(ActiveRecord::RecordNotFound)
    rescue Integrations::Bikebook::RepositoryRecord::Unreachable
    end
    @page_title = "#{params[:id]} | Bike Book"
    render Pages::Bikebook::SchemaViewer::Component.new(viewer: Integrations::Bikebook::Catalog.schema_viewer,
      document: Integrations::Bikebook::RepositoryRecord.document(params[:id]), record_id: params[:id], record:),
      status: record ? :ok : :service_unavailable
  end

  def correction
    body = params.dig(:correction, :body)
    vehicles = params.dig(:correction, :vehicles).to_s.strip
    page_url = url_from(request.referer)
    models = named_models(vehicles)
    feedback = Feedback.new(user: current_user, kind: :bikebook_correction,
      title: ["Bike Book correction", models.map { "#{it.manufacturer.short_name} #{it.name}" }.join(", ")].compact_blank.join(": ").truncate(255),
      feedback_hash: {page_url:, vehicles: vehicles.presence}.compact, body:)
    if body.present? && feedback.save
      flash[:success] = translation(:thanks_for_the_correction)
    else
      flash[:error] = translation(:correction_failed)
    end
    redirect_to page_url || bikebook_path
  end

  # The catalog's publish calls this once Cloudflare serves the new manifest, so it shows here at once rather than
  # within the 5 minutes the server keeps a manifest
  def published
    return head(:unauthorized) unless PUBLISHED_TOKEN.present? &&
      ActiveSupport::SecurityUtils.secure_compare(request.authorization.to_s, "Bearer #{PUBLISHED_TOKEN}")

    Integrations::Bikebook::Catalog.forget_manifest
    head(Integrations::Bikebook::Catalog.readable? ? :ok : :service_unavailable)
  end

  # For uptime monitoring: the page breaks whenever the catalog doesn't answer in the format it reads. Green or red, as /up is
  def up
    up = Integrations::Bikebook::Catalog.readable?
    render html: %(<!DOCTYPE html><html><body style="background-color: #{up ? "green" : "red"}"></body></html>).html_safe,
      status: up ? :ok : :service_unavailable
  end

  # /bikebook/m/segway/2025/gt3-pro, or without its m/, or its id alone, /m/segway/2025/gt3-pro, picks that vehicle ahead
  # of any already picked, with what's picked for it there
  def vehicle
    id = "m/#{params[:vehicle_model].delete_prefix("m/")}"
    picked, others = Integrations::Bikebook::Catalog.vehicle_entries(params[:vehicle_models])
      .partition { Integrations::Bikebook::Catalog.vehicle_id(it) == id }
    query = request.query_parameters.merge("vehicle_models" => [picked.first || id, *others].join(","))
    redirect_to ReadableQuery.path(bikebook_path, query)
  end

  private

  # The catalog's models among those named, in the order named
  def named_models(text)
    ids = text.split(/[\s,]+/).map { Integrations::Bikebook::Catalog.base_id(it) }.grep(Integrations::Bikebook::Catalog::MODEL_ID).uniq
    BikebookModel.includes(:manufacturer).where(catalog_id: ids).index_by(&:catalog_id).values_at(*ids).compact
  end

  # A model picked alone is its own page, canonically without the search's other params
  def render_vehicle(id)
    @page_url = "#{bikebook_url}?vehicle_models=#{id}"
    model = BikebookModel.record(id)
    # the browser's copy of the catalog can be newer than ours, and have it
    return render_page(status: :not_found) unless model

    @page_image = model["stock_photo"]
    overview = Pages::Bikebook::ModelOverview::Component.new(model:)
    @page_description = overview.description
    render_page(overview.title, overview:)
  rescue Integrations::Bikebook::Catalog::Unreachable
    # the browser loads the catalog itself, and a crawler keeps the model's page and comes back
    render_page(status: :service_unavailable)
  end

  def render_page(title = "Bike Book", status: :ok, overview: nil)
    @page_title = title
    # the icon is taller than wide, which the large card crops to a banner
    @twitter_card = "summary" unless @page_image
    @page_image ||= helpers.image_url("logos/bikebook.png")
    render Pages::Bikebook::Show::Component.new(current_user:, manifest_url: Integrations::Bikebook::Catalog::MANIFEST_URL,
      market: request.env["HTTP_CF_IPCOUNTRY"], state: EbikeRuleServices::StateLaws.state_from_location(request_location_hash),
      query: request.query_parameters, paint_colors: Color.displays, framed: request.headers["Sec-Fetch-Dest"] == "iframe", overview:), status:
  end
end
