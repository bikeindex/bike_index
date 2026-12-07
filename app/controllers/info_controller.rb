# frozen_string_literal: true

class InfoController < ApplicationController
  DONT_BUY_STOLEN_URL = "https://files.bikeindex.org/stored/dont_buy_stolen.pdf"

  def show
    @blog = Blog.friendly_find(params[:id])
    if @blog.blank?
      flash[:error] = "unable to find that page"
      redirect_to(news_path) && return
    elsif @blog.title_slug == Blog.membership_slug
      redirect_to("/membership") && return
    elsif @blog.title_slug == Blog.why_donate_slug
      redirect_to(donate_path) && return
    elsif @blog.title_slug == Blog.store_slug
      redirect_to(shop_path) && return
    elsif @blog.id == Blog.theft_rings_id
      redirect_to("/theft-rings") && return
    elsif @blog.blog?
      redirect_to(news_path(@blog.to_param)) && return
    end
    @page_id = "news_show" # Override to make styles same as news
  end

  def about
  end

  def where
    @organizations = Organization.show_on_map.includes(:locations)
    @locations = Location.shown.where(organization: Organization.show_on_map)
      .includes(:organization, address_record: %i[region_record country])
  end

  def serials
  end

  def protect_your_bike
  end

  def lightspeed
  end

  def privacy
  end

  def terms
  end

  def security
  end

  def vendor_terms
  end

  def resources
  end

  def membership
    @blog = Blog.friendly_find(Blog.membership_slug)
    @page_id = "news_show" # Override to make styles same as news
    render "show"
  end

  def donate
    # amount is a fixed payment, which the payments page takes
    return redirect_to_payment if params[:amount].present?

    render_donate_page(Pages::Donate::Page::Component.new(
      stripe_prices: StripePrice.active_for(current_currency),
      recovery_displays: RecoveryDisplay.with_photo,
      initial_amount: params[:initial_amount],
      referral_source: referral_source_param(:source),
      current_user:
    ))
  end

  def donate_year_end
    render_donate_page(Pages::Donate::YearEnd::Component.new(
      stripe_prices: StripePrice.active_for(current_currency),
      initial_amount: params[:initial_amount],
      referral_source: referral_source_param(:source),
      current_user:
    ))
  end

  def support_bike_index
    redirect_to_donation_or_payment
  end

  def support_the_index
    redirect_to_donation_or_payment
  end

  def support_the_bike_index
    redirect_to_donation_or_payment
  end

  def how_not_to_buy_stolen
    redirect_to(DONT_BUY_STOLEN_URL, allow_other_host: true)
  end

  def primary_activities
    respond_to do |format|
      format.csv { render plain: Spreadsheets::PrimaryActivities.to_csv }
    end
  end

  def wheel_sizes
    respond_to do |format|
      format.csv { render plain: Spreadsheets::WheelSizes.to_csv }
    end
  end

  private

  def render_donate_page(page)
    @page_title = "Support Bike Index"
    @skip_general_alert = true
    render SharedBlocks::Marketing::Wrapper::Component.new(page:)
  end

  def redirect_to_donation_or_payment
    params[:amount].present? ? redirect_to_payment : redirect_to(donate_url(params.permit(:source, :utm_campaign, :initial_amount, :currency)))
  end

  def redirect_to_payment
    redirect_to new_payment_path(amount: params[:amount], source: referral_source_param(:source))
  end
end
