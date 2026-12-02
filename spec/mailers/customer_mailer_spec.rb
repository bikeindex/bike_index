require "rails_helper"

RSpec.describe CustomerMailer, type: :mailer do
  let(:user) { FactoryBot.create(:user) }

  describe "welcome_email" do
    it "renders an email" do
      mail = CustomerMailer.welcome_email(user)
      expect(mail.subject).to eq("Welcome to Bike Index!")
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.to).to eq([user.email])
      expect(mail.tag).to eq "welcome_email"
      expect(mail.body.encoded).to_not match(/supported by/i)
      expect(mail.deliver_now.text_part.body.to_s).to include("Welcome to Bike Index")
    end
  end

  describe "confirmation_email" do
    it "renders email" do
      mail = CustomerMailer.confirmation_email(user)
      expect(mail.subject).to eq("Please confirm your Bike Index email!")
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.tag).to eq "confirmation_email"
      expect(mail.body.encoded).to include(CGI.escapeHTML(confirm_users_url(id: user.id, code: user.confirmation_token)))
      expect(mail.deliver_now.text_part.body.to_s).to include("Follow this link to sign in").and include("Sign in")
    end
    context "partner signup" do
      let(:user) { FactoryBot.create(:user_bikehub_signup) }
      it "renders bikehub partner email" do
        expect(user.partner_sign_up).to eq "bikehub"
        mail = CustomerMailer.confirmation_email(user)
        expect(mail.subject).to eq("Please confirm your Bike Index email!")
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(["contact@bikeindex.org"])
        expect(mail.tag).to eq "confirmation_email"
        expect(mail.body.encoded).to include(CGI.escapeHTML(confirm_users_url(id: user.id, code: user.confirmation_token, partner: "bikehub")))
        expect(mail.deliver_now.text_part.body.to_s).to include("Follow this link to sign in").and include("Sign in")
      end
    end
  end

  describe "password_reset_email" do
    it "renders email" do
      user.update_auth_token("token_for_password_reset")
      mail = CustomerMailer.password_reset_email(user)
      expect(mail.subject).to eq("Instructions to reset your password")
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.body.encoded).to match(user.token_for_password_reset)
      # And just to be sure, test the route a little more
      expect(mail.body.encoded).to match(/users\/update_password_form_with_reset_token\?token=#{user.token_for_password_reset}/)
      expect(mail.tag).to eq "password_reset_email"
      expect(mail.deliver_now.text_part.body.to_s).to include(user.token_for_password_reset).and include("Reset password")
    end
  end

  describe "magic_login_link_email" do
    it "renders email" do
      user.update_auth_token("magic_link_token")
      mail = CustomerMailer.magic_login_link_email(user)
      expect(mail.subject).to eq("Sign in to Bike Index")
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.body.encoded).to match(user.magic_link_token)
      expect(mail.tag).to eq "magic_login_link_email"
      expect(mail.deliver_now.text_part.body.to_s).to include(user.magic_link_token).and include("Sign in")
    end
  end

  describe "pos_registration_match_email" do
    let(:match) { FactoryBot.create(:pos_registration_match) }

    it "renders email" do
      mail = CustomerMailer.pos_registration_match_email(match, match.bike.user.email, match.bike.user)
      expect(mail.subject).to eq "Is this the same bike?"
      expect(mail.to).to eq [match.bike.user.email]
      expect(mail.tag).to eq "pos_registration_match_email"
      expect(mail.body.encoded).to include("/my_account/pos_registration_matches/#{match.id}")
    end

    context "to another email the shop registered it to" do
      let(:match) { FactoryBot.create(:pos_registration_match, :different_email) }

      it "links the token, and obscures the owner's email" do
        mail = CustomerMailer.pos_registration_match_email(match, "shop-customer@example.com")
        expect(mail.to).to eq ["shop-customer@example.com"]
        body = mail.body.encoded
        expect(body).to include("/pos_registration_matches/#{match.id}?token=#{match.token}", EmailNormalizer.obfuscate(match.bike.user.email),
          "moves this registration to that account")
        expect(body).not_to include(match.bike.user.email)
      end
    end
  end

  describe "pos_registration_merged_email" do
    let(:match) { FactoryBot.create(:pos_registration_match, :different_email, status: :merged) }

    it "renders email" do
      mail = CustomerMailer.pos_registration_merged_email(match, match.bike.user)
      expect(mail.subject).to eq "We combined your bike's registrations"
      expect(mail.to).to eq [match.bike.user.email]
      expect(mail.tag).to eq "pos_registration_merged_email"
      expect(mail.body.encoded).to include("another email address", "reply to this email")
    end
  end

  describe "donation ask" do
    let(:html) { CustomerMailer.welcome_email(user).deliver_now.html_part.body.to_s }
    let(:organization) { FactoryBot.create(:invoice_with_payment).organization }

    it "renders" do
      expect(html).to include(support_the_index_url)
    end

    context "paid organization member" do
      let(:user) { FactoryBot.create(:organization_role_claimed, organization:).user }

      it "doesn't render" do
        expect(html).to_not include(support_the_index_url)
      end
    end

    context "paid organization email domain" do
      let(:user) { FactoryBot.create(:user, email: "someone@paid-university.edu") }
      before { organization.update(user_email_domain: "paid-university.edu") }

      it "doesn't render" do
        expect(html).to_not include(support_the_index_url)
      end
    end
  end

  describe "additional_email_confirmation" do
    let(:user_email) { FactoryBot.create(:user_email) }
    it "renders email" do
      mail = CustomerMailer.additional_email_confirmation(user_email)
      expect(mail.subject).to match(/confirm/i)
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.tag).to eq "additional_email_confirmation"
      expect(mail.deliver_now.text_part.body.to_s).to include(user_email.email).and include("Verify email")
      expect(mail.text_part.body.to_s).to include("would like to add this email")
      expect(mail.text_part.body.to_s).not_to include("merge")
    end

    context "address with an account of its own" do
      let(:user_email) { FactoryBot.create(:user_email, email: FactoryBot.create(:user).email) }

      it "says the accounts will be merged" do
        expect(CustomerMailer.additional_email_confirmation(user_email).deliver_now.text_part.body.to_s)
          .to include("would like to merge this email").and include("merge these accounts")
      end
    end
  end

  describe "invoice_email" do
    context "donation" do
      let(:payment) { FactoryBot.create(:payment, user: user) }
      it "renders email" do
        mail = CustomerMailer.invoice_email(payment)
        expect(mail.subject).to eq("Thank you for supporting Bike Index!")
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(["contact@bikeindex.org"])
        expect(mail.body.encoded).to match "donation of"
        expect(mail.tag).to eq "invoice_email"
        expect(mail.deliver_now.text_part.body.to_s).to include("donation of")
      end
    end
    context "payment" do
      let(:payment) { FactoryBot.create(:payment, user: user, kind: "payment") }
      it "renders email" do
        mail = CustomerMailer.invoice_email(payment)
        expect(mail.subject).to eq("Thank you for supporting Bike Index!")
        expect(mail.to).to eq([user.email])
        expect(mail.from).to eq(["contact@bikeindex.org"])
        expect(mail.body.encoded).to_not match "donation of"
        expect(mail.tag).to eq "invoice_email"
        expect(mail.deliver_now.text_part.body.to_s).to include("payment of").and include("Thank you so much")
      end
    end
  end

  describe "stolen_bike_alert_email" do
    let!(:ownership) { FactoryBot.create(:ownership, bike: bike) }
    let(:bike) { FactoryBot.create(:stolen_bike) }
    let(:notification_hash) do
      {
        notification_type: "stolen_twitter_alerter",
        bike_id: bike.id,
        tweet_id: 69,
        tweet_string: "STOLEN - something special",
        tweet_account_screen_name: "bikeindex",
        tweet_account_name: "Bike Index",
        tweet_account_image: "https://pbs.twimg.com/profile_images/3384343656/33893b31d39d69fb4b85912489c497b0_bigger.png",
        location: "Everywhere",
        retweet_screen_names: %w[someother_screename and_another]
      }
    end
    let(:customer_contact) { FactoryBot.create(:customer_contact, info_hash: notification_hash, title: "CUSTOM CUSTOMER contact Title", bike: bike) }
    it "renders email" do
      mail = CustomerMailer.stolen_bike_alert_email(customer_contact)
      expect(mail.to).to eq([customer_contact.user_email])
      expect(mail.subject).to eq "CUSTOM CUSTOMER contact Title"
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.deliver_now.text_part.body.to_s).to include("spreading the word about").and include("bikeindex")
    end
  end

  describe "recovered_from_link" do
    let(:bike) { FactoryBot.create(:stolen_bike, cycle_type: "tall-bike") }
    let(:stolen_record) { bike.current_stolen_record }
    let!(:ownership) { FactoryBot.create(:ownership, bike: bike) }
    let(:recovered_description) { "Bike Index helped me find my stolen bike and get it back!" }
    before { stolen_record.add_recovery_information(recovered_description: recovered_description) }
    it "renders email" do
      mail = CustomerMailer.recovered_from_link(stolen_record)
      expect(mail.to).to eq([bike.owner_email])
      expect(mail.subject).to eq "Your tall bike has been marked recovered!"
      expect(mail.from).to eq(["bryan@bikeindex.org"])
      expect(mail.body.encoded).to match recovered_description
      expect(mail.deliver_now.text_part.body.to_s).to include(recovered_description).and include("was marked")
    end
  end

  describe "admin_contact_stolen_email" do
    let!(:ownership) { FactoryBot.create(:ownership, bike: bike) }
    let(:bike) { FactoryBot.create(:stolen_bike) }
    let(:user) { FactoryBot.create(:superuser, email: "something@stuff.com") }
    let(:customer_contact) do
      CustomerContact.create(user_email: bike.owner_email,
        creator_email: user.email,
        body: "some message",
        kind: :stolen_contact,
        bike_id: bike.id,
        title: "some title")
    end
    it "renders email" do
      mail = CustomerMailer.admin_contact_stolen_email(customer_contact)
      expect(mail.subject).to eq("some title")
      expect(mail.body.encoded).to match("some message")
      expect(mail.reply_to).to eq(["something@stuff.com"])
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.deliver_now.text_part.body.to_s).to include("some message")
    end
  end

  describe "stolen_notification_email" do
    let!(:bike) { FactoryBot.create(:stolen_bike, :with_ownership) }
    let(:sender) { FactoryBot.create(:user, email: "party@example.com") }
    let(:stolen_notification) { FactoryBot.create(:stolen_notification, subject: "test subject", message: "Test Message", reference_url: "something.com", bike: bike, sender: sender) }
    it "renders email and update sent_dates" do
      mail = CustomerMailer.stolen_notification_email(stolen_notification)
      expect(mail.subject).to eq(stolen_notification.subject)
      expect(mail.from.count).to eq(1)
      expect(mail.from.first).to eq("bryan@bikeindex.org")
      expect(mail.body.encoded).to match(stolen_notification.message)
      expect(mail.body.encoded).to match(stolen_notification.reference_url)
      expect(mail.deliver_now.text_part.body.to_s).to include(stolen_notification.message).and include(stolen_notification.reference_url)
      expect(mail.reply_to).to eq(["party@example.com"])
      expect(mail.cc).to eq(["bryan@bikeindex.org", "gavin@bikeindex.org"])
      stolen_notification.reload
      expect(stolen_notification.send_dates).to be_present
      expect(stolen_notification.send_dates[0]).to be_within(1).of(stolen_notification.updated_at.to_i)
      stolen_note = StolenNotification.where(id: stolen_notification.id).first
      mail2 = CustomerMailer.stolen_notification_email(stolen_note)
      expect(mail2.subject).to eq(stolen_notification.subject)
      stolen_notification.reload
      expect(stolen_notification.send_dates[1]).to be > stolen_notification.updated_at.to_i - 2
    end

    # Honeybadger 135003447: the bike box read the token off a nil current_ownership
    context "bike without a current ownership" do
      let!(:bike) { FactoryBot.create(:stolen_bike) }

      it "renders the bike link without a token" do
        expect(bike.current_ownership).to be_nil
        mail = CustomerMailer.stolen_notification_email(stolen_notification)
        expect(mail.deliver_now.html_part.body.to_s).to include(%(href="#{bike_url(bike)}"))
      end
    end
  end

  describe "updated_terms_email" do
    let(:user) { FactoryBot.create(:user) }
    it "renders email" do
      mail = CustomerMailer.updated_terms_email(user)
      expect(mail.subject).to eq "Bike Index Terms and Privacy Policy Update"
      expect(mail.from.count).to eq(1)
      expect(mail.from.first).to eq("gavin@bikeindex.org")
      expect(mail.body.encoded).to_not match "vendor terms"
      expect(mail.body.encoded).to match "binx-header-banner" # shared blue banner header, not the old logo
      expect(mail.body.encoded).to_not match "email_assets/logo.png"
      expect(mail.deliver_now.text_part.body.to_s).to include("Gavin Hoover and the Bike Index Team").and include("updated our privacy policy")
    end
  end

  describe "#bike_possibly_found_email" do
    it "renders the held_bike notification email" do
      bike = FactoryBot.create(:bike, serial_number: "he110")
      match = FactoryBot.create(:bike, serial_number: "HEllO")
      contact = CustomerContact.build_bike_possibly_found_notification(bike, match)

      mail = CustomerMailer.bike_possibly_found_email(contact)

      expect(mail.subject).to eq "We may have found your stolen #{bike.title_string}"
      expect(mail.from.count).to eq(1)
      expect(mail.from.first).to eq("contact@bikeindex.org")
      expect(mail.message_stream).to eq "outbound"
    end
  end

  describe "theft_survey" do
    let(:organization) { FactoryBot.create(:organization, name: "Wheelageddon") }
    let(:bike) { FactoryBot.create(:bike, :with_ownership_claimed, creation_organization: organization) }
    let(:notification) { Notification.create(kind: "theft_survey_2023", bike: bike, user: user) }
    it "raises" do
      expect(MailSnippet.count).to eq 0
      expect(notification).to be_valid
      expect {
        mail = CustomerMailer.theft_survey(notification)
        expect(mail).to be_blank
      }.to raise_error(/mail.snippet/i)
    end
    context "with mail_snippet" do
      let(:mail_snippet) { MailSnippet.create(kind: "theft_survey_2023", subject: "Survey!", body: "Dear Bike Index Registrant, a bike from a Bike Shop, view survey: https://example.com?respid=SURVEY_LINK_ID", is_enabled: true) }
      it "renders the mail" do
        expect(mail_snippet).to be_valid
        # Create a notification to verify survey_id increments
        Notification.create(kind: "theft_survey_2023")
        expect(notification.survey_id).to eq 2

        mail = CustomerMailer.theft_survey(notification)

        expect(mail.from).to eq(["gavin@bikeindex.org"])
        expect(mail.to).to eq([user.email])
        expect(mail.tag).to eq "theft_survey_2023"
        expect(mail.body.encoded.strip).to eq "Dear #{user.name}, a bike from Wheelageddon, view survey: https://example.com?respid=2"
        expect(mail.message_stream).to eq "outbound"
      end
    end
  end

  describe "newsletter" do
    let(:mail_snippet) { FactoryBot.build(:mail_snippet, kind: :newsletter) }
    let(:user) { FactoryBot.create(:user) }
    let(:mail) { CustomerMailer.newsletter(user:, mail_snippet:) }

    it "renders, includes unsubscribe" do
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.to).to eq([user.email])
      expect(mail.tag).to eq "newsletter"
      expect(mail.message_stream).to eq "default-newsletter"
      expect(mail.body.encoded).to match "unsubscribe"
      expect(mail.body.encoded).to match "PO Box 411574, San Francisco, CA 94141"
      expect(mail.body.encoded).to match "binx-header-banner" # shared blue banner header, not the old logo
      expect(mail.body.encoded).to_not match "email_assets/logo.png"
    end

    it "includes one-click unsubscribe headers, pointing at the POST endpoint" do
      expect(mail["List-Unsubscribe-Post"].value).to eq "List-Unsubscribe=One-Click"
      signed_id = mail["List-Unsubscribe"].value[%r{/users/(.+)/unsubscribe_update>\z}, 1]
      expect(User.find_signed(signed_id, purpose: :unsubscribe)).to eq user
    end
  end

  # TODO: Move to its own mailer?
  describe "marketplace_message_notification" do
    let(:marketplace_message) { FactoryBot.create(:marketplace_message) }
    it "delivers" do
      mail = CustomerMailer.marketplace_message_notification(marketplace_message)
      expect(mail.from).to eq(["contact@bikeindex.org"])
      expect(mail.to).to eq([marketplace_message.receiver.email])
      expect(mail.body.encoded.strip).to match marketplace_message.body
      expect(mail.message_stream).to eq "outbound"
    end
  end

  describe "user_alert_email" do
    let(:bike) do
      FactoryBot.create(:bike, :with_ownership_claimed, :with_stolen_record,
        cycle_type: "personal-mobility", latitude: nil, longitude: nil)
    end
    let(:user_alert) { FactoryBot.create(:user_alert, kind: "stolen_bike_without_location", bike:, user: bike.owner) }

    it "names the cycle type in the subject and the body" do
      mail = CustomerMailer.user_alert_email(user_alert)
      expect(mail.subject).to eq "Your stolen e-personal mobility device is missing its location"
      body = mail.body.encoded
      expect(body).to match "Your stolen e-personal mobility device is missing location"
      expect(body).to match "won't find your e-personal mobility device"
      expect(body).to_not match "personal-mobility"
    end
  end
end
