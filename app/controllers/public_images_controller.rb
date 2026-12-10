class PublicImagesController < ApplicationController
  before_action :ensure_authorized_to_update!, only: %i[edit update destroy is_private update_kind]
  before_action :ensure_authorized_to_create!, only: %i[create]

  def show
    @public_image = PublicImage.find(params[:id])
    if @public_image.present? && @public_image.bike?
      @owner_viewing = true if @public_image.imageable.current_ownership.present? && @public_image.imageable.owner == current_user
    end
  end

  def create
    if request.content_length.to_i > PublicImageUploader::MAX_FILE_SIZE
      max_size = ActiveSupport::NumberHelper.number_to_human_size(PublicImageUploader::MAX_FILE_SIZE)
      render(json: {error: translation(:image_too_large, size: max_size)}, status: 413) && return
    end
    @public_image = PublicImage.new(permitted_parameters)
    if params[:bike_id].present?
      @public_image.imageable = @bike
      @public_image.save
      render("create_revised") && return
    else
      @public_image.imageable = if params[:blog_id].present?
        Blog.find(params[:blog_id])
      elsif params[:mail_snippet_id]
        MailSnippet.find(params[:mail_snippet_id])
      else
        current_organization
      end
      render(json: {html: admin_image_html}) && return if @public_image.save

      render(json: {error: @public_image.errors.full_messages.to_sentence}, status: :unprocessable_entity) && return
    end
    flash[:error] = translation(:cannot_create)
    redirect_to @public_image.present? ? @public_image.imageable : user_root_url
  end

  def edit
  end

  def is_private
    @public_image.update_attribute :is_private, params[:is_private]
    head :ok
  end

  def update_kind
    @public_image.update_attribute :kind, params[:kind]
    head :ok
  end

  def update
    if params[:kind].present? # We're only updating kind
      @public_image.update(kind: params[:kind])
      head :ok
    elsif @public_image.update(permitted_parameters)
      redirect_to edit_bike_url(@public_image.imageable), notice: translation(:image_updated)
    else
      render :edit
    end
  end

  def destroy
    @imageable = @public_image.imageable
    imageable_id = @public_image.imageable_id
    imageable_type = @public_image.imageable_type
    if imageable_type == "MailSnippet"
      flash[:error] = translation(:cannot_delete)
      redirect_to(admin_organization_custom_layouts_path(imageable_id)) && return
    end
    if @public_image.evidence? && !current_user.superuser?
      return head(:forbidden) if request.format.json?

      flash[:error] = translation(:cannot_delete_evidence)
      redirect_back(fallback_location: edit_bike_url(imageable_id)) && return
    end
    image_path = public_image_path(@public_image)
    @public_image.destroy
    return head(:no_content) if request.format.json?

    flash[:success] = translation(:image_deleted)
    if imageable_type == "Blog"
      redirect_to(edit_admin_news_url(@imageable.title_slug), status: 303) && return
    else
      fallback_link = if imageable_type == "BikeVersion"
        edit_bike_version_url(imageable_id, edit_template: params[:edit_template])
      else
        edit_bike_url(imageable_id, edit_template: params[:edit_template])
      end
      # The image's own page is the referer when deleting from it, and it's gone
      if request.referer.to_s.include?(image_path)
        redirect_to(fallback_link)
      else
        redirect_back(fallback_location: fallback_link)
      end
    end
  end

  def order
    params[:list_of_photos]&.each_with_index do |id, index|
      image = PublicImage.unscoped.find(id)
      image.update_attribute :listing_order, index + 1 if current_user_image_authorized?(image)
    end
    head :ok
  end

  protected

  # Rendered here rather than built in JS, so the item UI::Forms::Files::UploadMultiple appends is
  # the same markup as the ones the page loaded with
  def admin_image_html
    render_to_string(partial: "public_images/admin_public_image", locals: {public_image: @public_image})
  end

  def ensure_authorized_to_create!
    if params[:bike_id].present?
      @bike = if params[:imageable_type] == "BikeVersion"
        BikeVersion.unscoped.find(params[:bike_id])
      else
        Bike.unscoped.find_id(params[:bike_id])
      end
      return true if @bike.authorized?(current_user)
    end
    # Otherwise, it's a blog image or an organization image (or someone messing about),
    # so ensure the current user is admin authorized
    return true if current_user&.superuser?

    render(json: {error: "Access denied"}, status: 401) && return
  end

  def current_user_image_authorized?(public_image)
    if public_image.bike?
      Bike.unscoped.find_by_id(public_image.imageable_id)&.authorized?(current_user) || false
    elsif public_image.imageable_type == "BikeVersion"
      BikeVersion.unscoped.without_deleted.find_by_id(public_image.imageable_id)&.authorized?(current_user) || false
    else
      current_user&.superuser? || false
    end
  end

  def permitted_parameters
    params.require(:public_image).permit(:image, :name, :imageable, :listing_order, :remote_image_url, :is_private)
  end

  def ensure_authorized_to_update!
    @public_image = PublicImage.unscoped.find(params[:id])
    unless current_user_image_authorized?(@public_image)
      render(json: {error: "Access denied"}, status: 401) && return if request.format.json?

      flash[:error] = translation(:no_permission_to_edit)
      redirecting_path = @public_image.bike? ? RegistrationView.path(@public_image.imageable, user: current_user, session:) : user_root_url
      redirect_to(redirecting_path) && return
    end
  end
end
