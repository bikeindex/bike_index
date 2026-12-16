# frozen_string_literal: true

# /identify: a phone page for field staff to identify an e-bike from Bike Book, compare it with what they see, check
# the registry for its serial and see the state's rules. Its steps are GETs carrying the lookup in the query, so a
# result is a link, and anyone can use it signed out. Each lookup is recorded as one OfficerLookup row
class IdentifyController < ApplicationController
  FLOW_PARAMS = %i[state vehicle_models search entry qr_host lookup].freeze
  ANSWER_PARAMS = %i[pedals_work throttle throttle_speed assist_speed watts label].freeze
  UUID = /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/
  PARTNER_KINDS = %w[law_enforcement school municipality].freeze

  before_action :authenticate_user, only: :bikebook
  # Each is redirected to from a Turbo form's submission
  before_action :force_html_response, only: %i[show result]
  before_action :assign_place, except: %i[registry scanned]
  before_action { @page_title = translation(:page_title, controller_method: :show) }

  def show
    render Pages::Identify::Show::Component.new(place: @place, detected: @detected, outside_us: @outside_us,
      manifest_url: Integrations::Bikebook::Catalog::MANIFEST_URL, flow: flow_params.except(:lookup, :vehicle_models, :search))
  end

  def check
    render Pages::Identify::Check::Component.new(field_check:, flow: flow_params.merge(lookup: lookup_uuid))
  end

  def result
    check = field_check
    record_lookup(lookup_uuid, check.lookup_attributes.merge(entry_method: entry_method(check), organization_id: partner_organization_id,
      user_id: current_user&.id, search_text: (search_text if check.spec.nil?), qr_host:, city: (request_location_hash[:city] if @detected)))
    render Pages::Identify::Result::Component.new(field_check: check, search: search_text,
      flow: flow_params.merge(lookup: lookup_uuid), answers: answer_params, signed_in: current_user.present?)
  end

  # A Bike Index sticker scanned on /identify: a stolen bike's page, or the result for its Bike Book model
  def scanned
    bike_sticker = BikeSticker.lookup_with_fallback(params[:scanned_id], user: current_user)
    record_user_event(:sticker_scan, organization: passive_organization, bike_id: bike_sticker.bike_id) if bike_sticker.present?
    bike = bike_sticker&.bike
    model_id = bike&.vehicle_specification&.bikebook_model&.catalog_id
    if bike.nil?
      flash[:error] = bike_sticker ? translation(:sticker_unlinked) : translation(:sticker_not_found, scanned_id: params[:scanned_id])
      redirect_to identify_path(state: params[:state].presence)
    elsif model_id && !bike.status_stolen?
      redirect_to identify_result_path(state: params[:state].presence, vehicle_models: model_id, entry: "qr_bike_index", lookup: SecureRandom.uuid)
    else
      redirect_to RegistrationView.path(bike.id, user: current_user, session:, scanned_id: params[:scanned_id])
    end
  end

  # The serial isn't kept: the lookup records only that it was checked, and whether a stolen bike matched. A single
  # match opens its page, which shows its owner's details to whoever may see them
  def registry
    serial = params[:serial].to_s.strip
    if serial.blank?
      flash[:error] = translation(:serial_blank)
      return redirect_back(fallback_location: identify_path)
    end

    bikes = Bike.search(BikeSearchable.searchable_interpreted_params({serial:, stolenness: "all"}, ip: forwarded_ip_address))
    record_lookup(lookup_uuid, serial_checked: true, stolen_match: bikes.status_stolen.exists?) if valid_lookup?
    matches = bikes.limit(2).pluck(:id)
    redirect_to(matches.one? ? RegistrationView.path(matches.first, user: current_user, session:) : search_registrations_path(serial:, stolenness: "all"))
  end

  # A model Bike Book lacks, for its team to review as they do a correction
  def bikebook
    check = field_check
    feedback = Feedback.new(user: current_user, kind: :bikebook_correction, title: "Bike Book missing model: #{search_text}".truncate(255),
      body: bikebook_body(check), feedback_hash: {searched: search_text, answers: check.lookup_attributes[:answers], region: @place&.dig(:code)}.compact)
    if feedback.save
      record_lookup(lookup_uuid, sent_to_bikebook: true) if valid_lookup?
      flash[:success] = translation(:sent_to_bikebook)
    else
      flash[:error] = translation(:not_sent_to_bikebook)
    end
    redirect_to identify_result_path(flow_params.merge(answer_params))
  end

  private

  # The state picked, else the visitor's where it's a US state. Only US states have rules here for now
  def assign_place
    detected = EbikeRuleServices::Places.from_location(request_location_hash)
    chosen = EbikeRuleServices::Places.find(params[:state])
    @place = [chosen, detected].compact.find { EbikeRuleServices::Places.us?(it) }
    @detected = @place.present? && @place == detected
    @outside_us = chosen.nil? && detected.present? && !EbikeRuleServices::Places.us?(detected)
  end

  def field_check = EbikeRuleServices::FieldCheck.from_params(params.permit(:vehicle_models, *ANSWER_PARAMS), place: @place)

  def flow_params = params.permit(*FLOW_PARAMS).to_h.symbolize_keys.merge(state: @place&.dig(:code)).compact_blank

  def answer_params = params.permit(*ANSWER_PARAMS).to_h.symbolize_keys.compact_blank

  def valid_lookup? = params[:lookup].to_s.match?(UUID)

  # A lookup reached without one, as from a shared link, is a new one
  def lookup_uuid = @lookup_uuid ||= valid_lookup? ? params[:lookup] : SecureRandom.uuid

  def search_text = params[:search].to_s.squish.truncate(255).presence

  def qr_host = (params[:qr_host].to_s.downcase[/\A[a-z0-9.-]{1,253}\z/] if params[:entry] == "qr_other")

  def entry_method(check)
    return params[:entry] if OfficerLookup.entry_methods.key?(params[:entry])

    (check.spec || search_text) ? "model_search" : "questions_only"
  end

  # A partner's member, whose staff the partner's report counts
  def partner_organization_id
    return if current_user.blank?

    [passive_organization, *current_user.organizations].compact.find { PARTNER_KINDS.include?(it.kind) }&.id
  end

  def bikebook_body(check)
    answers = check.lookup_attributes[:answers].map { |key, value| "#{key}: #{value}" }.join(", ")
    ["Searched: #{search_text}", "Answers: #{answers}", "State: #{@place&.dig(:name)}"].join("\n")
  end

  # Recording a lookup never holds up or breaks the page
  def record_lookup(uuid, attributes) = Rails.error.handle { RecordOfficerLookupJob.perform_async(uuid, attributes.as_json) }
end
