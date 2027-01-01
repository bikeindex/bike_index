class BikesController < Bikes::BaseController
  skip_before_action :verify_authenticity_token, only: %i[create]
  skip_before_action :redirect_scanned_id, except: %i[show update pdf resolve_token]
  before_action :hand_off_to_redesign, only: %i[show]
  # Redeclared to run behind the hand-off, since registrations#show repeats them
  before_action :find_bike, only: %i[show update pdf resolve_token]
  before_action :assign_current_organization, only: %i[show]
  before_action :ensure_user_allowed_to_edit, only: %i[update pdf]
  before_action :sign_in_if_not!, only: %i[show]
  before_action :render_ad, only: %i[show]
  around_action :set_reading_role, only: %i[show]

  def show
    redirect_to(format: "png") && return if request.format == "gif"

    if @bike.current_stolen_record.present?
      # Show contact owner box on load - happens if user has clicked on it and then logged in
      @contact_owner_open = @bike.contact_owner?(current_user) && contact_owner_param?
      @stolen_record = @bike.current_stolen_record
    end
    if current_user.present? && BikeServices::Displayer.display_impound_claim?(@bike, current_user)
      impound_claims = @bike.impound_claims_claimed.where(user_id: current_user.id)
      @contact_owner_open = contact_owner_param?
      @impound_claim = impound_claims.not_rejected.last
      @impound_claim ||= @bike.current_impound_record&.impound_claims&.build
      @submitted_impound_claims = impound_claims.where.not(id: @impound_claim.id).submitted
    end

    if params[:scanned_id].present?
      @bike_sticker = BikeSticker.lookup_with_fallback(params[:scanned_id], organization_id: params[:organization_id], user: current_user)
    end
    @show_for_sale = show_for_sale?(@bike)
    find_token
    respond_to do |format|
      format.html do
        record_user_event(:registration_view, organization: passive_organization, bike_id: @bike.id) if params[:scanned_id].blank?
        ActiveRecord::Associations::Preloader.new(records: [@bike], associations: {public_images: {file_attachment: :blob}}).call
        render :show
      end
      format.png do
        expires_in 1.day, public: true
        qrcode = RQRCode::QRCode.new(bike_url(@bike))
        render plain: qrcode.as_png(size: 1200, border_modules: 0), template: nil, format: :png
      end
    end
  end

  def pdf
    if @bike.current_stolen_record.present?
      @stolen_record = @bike.current_stolen_record
    end
    filename = "Registration_" + @bike.updated_at.strftime("%m%d_%H%M")[0..]
    unless @bike.pdf.present? && @bike.pdf.file.filename == "#{filename}.pdf"
      pdf = render_to_string pdf: filename, template: "pages/bikes/pdf"
      save_path = "#{Rails.root}/tmp/#{filename}.pdf"
      File.open(save_path, "wb") do |file|
        file << pdf
      end
      # @bike.pdf = File.open(pdf, 'wb') { |file| file << pdf }
      @bike.pdf = File.open(save_path)
      @bike.save
    end
    # render pdf: 'registration_pdf', show_as_html: true
    redirect_to @bike.pdf.url
  end

  def scanned
    @bike_sticker = BikeSticker.lookup_with_fallback(scanned_id, organization_id: params[:organization_id], user: current_user)
    record_user_event(:sticker_scan, organization: passive_organization, bike_id: @bike_sticker.bike_id) if @bike_sticker.present?
    if @bike_sticker.blank?
      flash[:error] = translation(:unable_to_find_sticker, scanned_id: params[:scanned_id])
      redirect_to user_root_url
    elsif @bike_sticker.bike.present?
      redirect_to(RegistrationView.path(@bike_sticker.bike_id, user: current_user, session:, scanned_id: params[:scanned_id], organization_id: params[:organization_id])) && return
    elsif current_user.present?
      if current_user.member_of?(@bike_sticker.organization)
        set_passive_organization(@bike_sticker.organization)
        redirect_to(organization_registrations_path(organization_id: passive_organization.to_param, bike_sticker: @bike_sticker.code)) && return
      else
        @bikes = current_user.bikes.reorder(created_at: :desc).limit(100)
      end
    end
  end

  def spokecard
    @qrcode = "#{bike_url(Bike.find_id(params[:id]))}.png"
    render layout: false
  end

  def new
    unless current_user.present?
      store_return_to(new_bike_path(b_param_token: params[:b_param_token], stolen: params[:stolen]))
      flash[:notice] = translation(:please_sign_in_to_register)
      redirect_to(new_user_path) && return
    end
    find_or_new_b_param
    redirect_to(RegistrationView.path(@b_param.created_bike_id, user: current_user, session:)) && return if @b_param.created_bike.present?

    # Let them know if they sent an invalid b_param token - notice rather than error because we're aggressive about removing b_params
    flash[:notice] = translation(:we_couldnt_find_that_registration) if @b_param.id.blank? && params[:b_param_token].present?
    @bike ||= BikeServices::Builder.build(@b_param, new_bike_attrs)
    @organization = @bike.creation_organization
    @page_errors = @b_param.bike_errors
  end

  def create
    find_or_new_b_param
    org_param = (@b_param.organization || current_organization)&.slug # Protect from nil - see #2308
    if params.dig(:bike, :embeded).present? && org_param.present? # NOTE: if embeded, doesn't verify csrf token
      redirect_to(edit_bike_url(@b_param.created_bike)) && return if @b_param.created_bike.present?
      # Have to do in the controller, before assigning
      @b_param.image = params[:bike].delete(:image) if params.dig(:bike, :image).present?
      # These params replace the b_param's rather than merging into them, so a resubmission
      # after an error has to carry the signed id already stored
      signed_id = params[:bike].delete(:image_signed_id).presence || @b_param.image_signed_id
      @b_param.update(params: permitted_bparams.merge({"image_signed_id" => signed_id}.compact),
        origin: (params[:bike][:embeded_extended] ? "embed_extended" : "embed"))
      @bike = BikeServices::Register.create_legacy_bike(@b_param, ip_address: forwarded_ip_address)
      if @bike.errors.any?
        flash[:error] = @b_param.bike_errors.to_sentence
        if params[:bike][:embeded_extended]
          redirect_to(embed_extended_organization_url(id: org_param, b_param_id_token: @b_param.id_token)) && return
        else
          redirect_to(embed_organization_url(id: org_param, b_param_id_token: @b_param.id_token)) && return
        end
      elsif params[:bike][:embeded_extended]
        flash[:success] = translation(:bike_was_sent_to, bike_type: @bike.type, owner_email: @bike.owner_email)
        @persist_email = Binxtils::InputNormalizer.boolean(params[:persist_email])
        redirect_to(embed_extended_organization_url(org_param, email: @persist_email ? @bike.owner_email : nil)) && return
      else
        redirect_to(controller: :organizations, action: :embed_create_success, id: org_param, bike_id: @bike.id) && return
      end
    elsif verified_request?
      if @b_param.created_bike.present?
        redirect_to(edit_bike_url(@b_param.created_bike)) && return
      end

      @b_param.clean_params(permitted_bparams)
      @bike = BikeServices::Register.create_legacy_bike(@b_param, ip_address: forwarded_ip_address)
      if @bike.errors.any?
        redirect_to new_bike_url(b_param_token: @b_param.id_token)
      else
        flash[:success] = translation(:bike_was_added)
        redirect_to edit_bike_url(@bike)
      end
    else
      flash[:error] = "Unable to verify request, please sign in again"
      redirect_back(fallback_location: user_root_url)
    end
  end

  def update
    remove_params_replacing if @from_before_merge
    if params[:bike].present?
      begin
        @bike = BikeServices::Updator.new(user: current_user, bike: @bike, params:, current_ownership: @current_ownership).update_available_attributes
      rescue => e
        flash[:error] = e.message
        # Sometimes, weird things error. In production, Don't show a 500 page to the user
        # ... but in testing or development re-raise error to make stack tracing better
        raise e unless Rails.env.production?
      end
    end

    if Binxtils::InputNormalizer.boolean(params[:organization_ids_can_edit_claimed_present]) || params.key?(:organization_ids_can_edit_claimed)
      update_organizations_can_edit_claimed(@bike, params[:organization_ids_can_edit_claimed])
    end
    assign_bike_stickers(params[:bike_sticker]) if params[:bike_sticker].present?
    assign_strava_gear if params.key?(:strava_gear_id)
    # reload clears errors, so a failed save's messages go in the flash first
    flash[:error] ||= @bike.errors.full_messages.to_sentence if @bike.errors.any?
    @bike = @bike.reload

    @edit_templates = nil # update templates in case bike state has changed
    if flash[:error].present?
      redirect_to(edit_bike_url(@bike, edit_template: params[:edit_template])) && return
    else
      flash[:success] ||= translation(:bike_was_updated)
      return if return_to_if_present

      # Go directly to theft_details after reporting stolen
      next_template = params[:edit_template]
      next_template = "theft_details" if next_template == "report_stolen" && @bike.status_stolen?
      redirect_to(edit_bike_url(@bike, edit_template: next_template)) && return
    end
  end

  def resolve_token
    if params[:token_type] == "graduated_notification"
      matching_notification = GraduatedNotification.where(bike_id: @bike.id, marked_remaining_link_token: params[:token]).first
      if matching_notification.present? && matching_notification.processed?
        if matching_notification.marked_remaining_at.blank?
          matching_notification.mark_remaining!(marked_remaining_by_id: current_user&.id)
        end
        flash[:success] = translation(:marked_remaining, bike_type: @bike.type)
      else
        flash[:error] = translation(:unable_to_find_graduated_notification)
      end
    else
      matching_notification = @bike.parking_notifications.where(retrieval_link_token: params[:token]).first
      if matching_notification.present?
        if matching_notification.active?
          flash[:success] = translation(:bike_type_marked_retrieved, bike_type: @bike.type_titleize)
          # Quick hack to skip making another endpoint
          retrieved_kind = params[:user_recovery].present? ? "user_recovery" : "link_token_recovery"
          matching_notification.mark_retrieved!(retrieved_by_id: current_user&.id, retrieved_kind: retrieved_kind)
        elsif matching_notification.impounded? || matching_notification.impound_record_id.present?
          flash[:error] = translation(:notification_impounded, bike_type: @bike.type, org_name: matching_notification.organization.short_name)
        else
          # It's probably marked retrieved - but it could be something else (status: resolved_otherwise)
          flash[:notice] = translation(:notification_already_retrieved, bike_type: @bike.type)
        end
      else
        flash[:error] = translation(:unable_to_find_parking_notification)
      end
    end

    redirect_to RegistrationView.path(@bike.id, user: current_user, session:)
  end

  private

  # The redesign page's ui--collapse leaves contact_owner=0 in a URL a viewer can carry
  # here, and .present? would read that as open
  def contact_owner_param?
    Binxtils::InputNormalizer.boolean(params[:contact_owner])
  end

  # An id that decodes to nothing has no registration path, so find_bike 404s it
  def hand_off_to_redesign
    return if !request.format.html? || RegistrationView.show_legacy?(user: current_user, session:)

    id = ShortId.decode("Bike", params[:id])
    redirect_to(registration_path(id, request.query_parameters)) if id.present?
  end

  def show_for_sale?(bike)
    return true if bike.status_with_owner? && bike.is_for_sale?
    return false unless params[:view_as] == "marketplace_preview" &&
      BikeServices::ShowViews.marketplace_preview?(bike:, current_user:)

    @marketplace_preview = true
  end

  def new_bike_attrs
    # Fallback to active (i.e. passed organization_id), then passive_organization
    # NOTE: organization passed here is overridden by existing BParam params
    BParam.status_hash_from_params(params)
      .merge(organization: current_organization || passive_organization)
  end

  # A page from before the merge lists the organizations, their permissions and Strava gear in full, and an address
  # that may only be its default, which would replace the merged registration's. The owner is told, in case they'd
  # changed them
  def remove_params_replacing
    removed = params.extract!(:organization_ids_can_edit_claimed_present, :organization_ids_can_edit_claimed, :strava_gear_id).keys +
      [params[:bike]&.delete(:bike_organization_ids)]
    removed << params[:bike]&.delete(:address_record_attributes) if @bike.address_set_manually
    flash[:notice] = translation(:not_changed, scope: %i[controllers bikes remove_params_replacing]) if removed.any?(&:present?)
  end

  def render_ad
    @ad = true
  end
end
