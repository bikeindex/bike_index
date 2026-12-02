class CustomerMailer < ApplicationMailer
  helper TranslationHelper

  default content_type: "multipart/alternative",
    parts_order: ["text/calendar", "text/plain", "text/html", "text/enriched"]

  helper :bike

  def welcome_email(user)
    @user = user

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @user.email, tag: __callee__)
    end
  end

  def confirmation_email(user)
    @user = user
    @partner = @user.partner_sign_up # read by the email layout
    component = Emails::ConfirmationEmail::Component.new(user:)

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @user.email, tag: __callee__) { |format| format.html { render component } }
    end
  end

  def password_reset_email(user, return_to: nil)
    @user = user
    @url = update_password_form_with_reset_token_users_url(token: @user.token_for_password_reset, return_to:)

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @user.email, tag: __callee__)
    end
  end

  def magic_login_link_email(user, return_to: nil)
    @user = user
    @url = magic_link_session_url(token: @user.magic_link_token, return_to:)

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @user.email, tag: __callee__)
    end
  end

  def additional_email_confirmation(user_email)
    @user_email = user_email
    @user = @user_email.user
    @merging = User.merged_by_adding_email(user_email.email, user_id: user_email.user_id).present?

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @user_email.email, tag: __callee__)
    end
  end

  def invoice_email(payment)
    @payment = payment
    @user = payment.user

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @payment.email, tag: __callee__)
    end
  end

  def newsletter(user:, mail_snippet:)
    @user = user
    @_action_has_layout = false # layout is manually included here
    @mail_snippet_body = mail_snippet.body
    @title = mail_snippet.subject
    @unsubscribe_signed_id = @user.unsubscribe_signed_id

    # RFC 8058 one-click, required by Gmail and Yahoo for bulk senders
    headers["List-Unsubscribe"] = "<#{unsubscribe_update_user_url(@unsubscribe_signed_id)}>"
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"

    mail(to: @user.email, subject: @title, tag: __callee__, message_stream: "default-newsletter")
  end

  def theft_survey(notification)
    mail_snippet = MailSnippet.theft_survey_2023.first
    raise "Missing theft survey mail snippet" if mail_snippet.blank?

    mail_body = mail_snippet.body.gsub("SURVEY_LINK_ID", notification.survey_id.to_s)
    if notification.user&.name.present?
      mail_body = mail_body.gsub(/Bike Index Registrant/i, notification.user.name)
    end

    # Also replace organization if it's present
    organization = notification.bike.creation_organization
    mail_body = mail_body.gsub("a Bike Shop", organization.name) if organization.present?

    mail(to: notification.calculated_message_channel_target, from: "gavin@bikeindex.org",
      subject: mail_snippet.subject, body: mail_body + "\n\n\n\n", tag: notification.kind)
  end

  def stolen_bike_alert_email(customer_contact)
    @customer_contact = customer_contact
    @info = customer_contact.info_hash
    @bike = customer_contact.bike
    @bike_type = @bike.type
    @user = @customer_contact.user

    @location = @info["location"]
    @bike_url = "https://bikeindex.org/bikes/#{@bike.id}"
    @retweet_screen_names = @info["retweet_screen_names"]
    @twitter_account_image_url = @info["tweet_account_image"]
    @tweet_account_name = @info["tweet_account_name"]
    @tweet_account_screen_name = @info["tweet_account_screen_name"]
    @twitter_account_url = "https://twitter.com/#{@tweet_account_screen_name}"
    tweet_id = @info["tweet_id"]
    @tweet_url = "https://twitter.com/#{@tweet_account_screen_name}/status/#{tweet_id}"
    @tweet_text = @info["tweet_string"]&.split("https://bikeindex.org")&.first

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @customer_contact.user_email,
        subject: @customer_contact.title,
        tag: __callee__)
    end
  end

  def theft_alert_email(theft_alert, notification)
    @theft_alert = theft_alert
    @notification = notification
    title = if @notification.kind == "theft_alert_posted"
      "Your promoted alert advertisement is live!"
    end
    mail(to: @notification.user.email,
      subject: title,
      from: "gavin@bikeindex.org",
      tag: __callee__)
  end

  def admin_contact_stolen_email(customer_contact)
    @customer_contact = customer_contact
    @user = customer_contact.user
    @bike = @customer_contact.bike
    return if @bike.blank?

    I18n.with_locale(@user&.preferred_language) do
      mail(
        to: @customer_contact.user_email,
        sender: @customer_contact.creator_email,
        reply_to: @customer_contact.creator_email,
        subject: @customer_contact.title,
        tag: __callee__
      )
    end
  end

  def stolen_notification_email(stolen_notification)
    @stolen_notification = stolen_notification
    @user = stolen_notification.receiver
    @mail_snippet = stolen_notification.mail_snippet

    I18n.with_locale(@user&.preferred_language) do
      mail(
        to: @stolen_notification.receiver_email,
        cc: ["bryan@bikeindex.org", "gavin@bikeindex.org"],
        reply_to: @stolen_notification.sender.email,
        from: "bryan@bikeindex.org",
        subject: @stolen_notification.subject || default_i18n_subject(bike_type: @stolen_notification.bike.type),
        tag: __callee__
      )
    end

    dates = stolen_notification.send_dates_parsed + [Time.current.to_i]
    stolen_notification.update_attribute :send_dates, dates
  end

  def user_alert_email(user_alert)
    @user_alert = user_alert
    @user = @user_alert.user

    I18n.with_locale(@user&.preferred_language) do
      mail(
        to: @user.email,
        from: "bryan@bikeindex.org",
        subject: @user_alert.email_subject,
        tag: __callee__
      )
    end
  end

  def bike_possibly_found_email(contact)
    @bike = contact.bike
    @user = User.fuzzy_email_find(@bike.owner_email)
    @match = contact.matching_bike

    I18n.with_locale(@user&.preferred_language || I18n.default_locale) do
      mail(to: @bike.owner_email,
        subject: "We may have found your stolen #{@bike.title_string}",
        tag: __callee__)
    end
  end

  # To the owner, or the other email the shop registered it to, which may have no account
  def pos_registration_match_email(pos_registration_match, email, user = nil)
    @user = user
    pos_bike = pos_registration_match.pos_bike
    component = Emails::PosRegistrationMatch::Component.new(bike: pos_registration_match.bike, pos_bike:,
      pos_registration_match:)

    I18n.with_locale(@user&.preferred_language) do
      mail(to: email, subject: default_i18n_subject(bike_type: pos_bike.type), tag: __callee__) do |format|
        format.html { render component }
      end
    end
  end

  # After another email the shop registered it to said to merge, so the owner can tell us if it's wrong
  def pos_registration_merged_email(pos_registration_match, user)
    @user = user
    pos_bike = pos_registration_match.pos_bike
    component = Emails::PosRegistrationMerged::Component.new(pos_registration_match:)

    I18n.with_locale(@user.preferred_language) do
      mail(to: @user.email, subject: default_i18n_subject(bike_type: pos_bike.type), tag: __callee__) do |format|
        format.html { render component }
      end
    end
  end

  def recovered_from_link(stolen_record)
    @stolen_record = stolen_record
    @bike = stolen_record.bike
    @bike_type = @bike.type
    @recovering_user = stolen_record.recovering_user

    I18n.with_locale(@bike.owner&.preferred_language) do
      mail(
        to: [@bike.owner_email],
        from: "bryan@bikeindex.org",
        subject: default_i18n_subject(bike_type: @bike_type),
        tag: __callee__
      )
    end
  end

  def updated_terms_email(user)
    @user = user
    @_action_has_layout = false # layout is manually included here

    I18n.with_locale(@user&.preferred_language) do
      mail(to: @user.email,
        from: '"Gavin Hoover" <gavin@bikeindex.org>',
        tag: __callee__)
    end
  end

  def marketplace_message_notification(marketplace_message)
    @marketplace_message = marketplace_message
    @user = @marketplace_message.receiver
    @marketplace_listing = @marketplace_message.marketplace_listing
    # TODO: Specific layout for these, rather than just skipping header
    @skip_header = true

    @message_url = my_account_message_url(id: @marketplace_message.id, anchor: "message-#{@marketplace_message.id}")

    I18n.with_locale(@user&.preferred_language) do
      mail(
        to: @user.email,
        subject: @marketplace_message.subject,
        references: @marketplace_message.email_references_id,
        tag: __callee__
      )
    end
  end

  # BCC'd to the inbox so the reply shows in its Gmail thread
  def bug_report_reply(notification, message)
    bug_report = notification.notifiable
    receiver = bug_report.receiver || CONTACT_EMAIL
    original_message_id = bug_report.message_id&.then { "<#{it}>" }
    headers[BugReportsMailbox::REPLY_HEADER] = bug_report.id.to_s

    mail(to: notification.message_channel_target, from: "\"Bike Index\" <#{receiver}>", reply_to: receiver, bcc: receiver,
      subject: "Re: #{bug_report.subject}", in_reply_to: original_message_id, references: original_message_id,
      content_type: "text/plain", body: message, tag: __callee__)
  end
end
