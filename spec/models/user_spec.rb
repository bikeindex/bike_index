require "rails_helper"

RSpec.describe User, type: :model do
  it_behaves_like "address_recorded"
  it_behaves_like "address_recorded_within_bounding_box"

  describe "address factories" do
    let(:user) { FactoryBot.create(:user, :with_address_record, address_in: :amsterdam) }
    let(:address_record) { user.reload.address_record }
    let(:target_attrs) do
      {city: "Amsterdam", region_string: "North Holland", country_id: Country.netherlands.id,
       user_id: user.id, kind: "user"}
    end

    it "is valid" do
      expect(AddressRecord.count).to eq 0
      expect(user.address_record_id).to be_present
      expect(address_record.reload.user_id).to eq user.id
      expect(address_record.kind).to eq "user"
      expect(address_record.reload).to have_attributes target_attrs
      expect(address_record.to_coordinates.map(&:round)).to eq([52, 5])
      expect(user.to_coordinates).to eq(address_record.to_coordinates)
      expect(AddressRecord.pluck(:id)).to eq([address_record.id])
    end
  end

  describe ".ambassadors" do
    context "given ambassadors and no org filter" do
      it "returns any and only users who are ambassadors" do
        FactoryBot.create(:user)
        FactoryBot.create(:developer)
        ambassadors = FactoryBot.create_list(:ambassador, 3)

        found_ambassadors = User.ambassadors

        expect(found_ambassadors.pluck(:id).sort).to eq(ambassadors.map(&:id).sort)
      end
    end

    context "with no ambassadors" do
      it "returns an empty array" do
        expect(User.ambassadors).to eq([])
      end
    end

    context "with no matching users" do
      it "returns an empty array" do
        FactoryBot.create(:developer)
        expect(User.ambassadors).to eq([])
      end
    end
  end

  describe "create user_email" do
    it "creates a user_email on create" do
      user = FactoryBot.create(:user_confirmed)
      expect(user.user_emails.count).to eq 1
      expect(user.email).to eq user.user_emails.first.email
    end
  end

  describe "validate" do
    describe "create" do
      subject { User.new(FactoryBot.attributes_for(:user)) }
      before :each do
        expect(subject.valid?).to be_truthy
      end

      it "is invalid if email is invalid" do
        subject.email = "+response.write(9515797*9796573)+"
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages.to_s).to match(/email/i)
      end

      it "requires password on create" do
        subject.password = nil
        subject.password_confirmation = nil
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:password].include?("can't be blank")).to be_truthy
      end

      it "requires password and confirmation to match" do
        subject.password_confirmation = "wtf"
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:password_confirmation].include?("doesn't match confirmation")).to be_truthy
      end

      it "requires at least 8 characters for the password" do
        subject.password = "hi"
        subject.password_confirmation = "hi"
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:password].include?("is too short (minimum is 12 characters)")).to be_truthy
      end

      it "allows at most bcrypt's 72 bytes for the password" do
        too_long = ["is too long (maximum is 72 characters, slightly fewer if you include accents, non-Latin characters or emoji)"]
        subject.password = "a" * 72
        subject.password_confirmation = "a" * 72
        expect(subject.valid?).to be_truthy
        subject.password = "a" * 73
        subject.password_confirmation = "a" * 73
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:password]).to eq too_long
        subject.password = "bike lock " + "é" * 32
        subject.password_confirmation = subject.password
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:password]).to eq too_long
      end

      it "makes sure there is at least one letter" do
        subject.password = "1234567890"
        subject.password_confirmation = "1234567890"
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:password].include?("must contain at least one letter")).to be_truthy
      end

      it "doesn't let unconfirmed users have the same password" do
        FactoryBot.create(:user, email: subject.email)
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:email]).to be_present
      end

      it "doesn't let confirmed users have the same password" do
        FactoryBot.create(:user_confirmed, email: subject.email)
        expect(subject.valid?).to be_falsey
        expect(subject.errors.messages[:email]).to be_present
      end

      it "validates preferred_language" do
        subject.preferred_language = nil
        expect(subject).to be_valid
        subject.preferred_language = "en"
        expect(subject).to be_valid
        subject.preferred_language = "klingon"
        expect(subject).to_not be_valid
        # We have actually make preferred_language nil, or some with_locale calls can break
        user = FactoryBot.create(:user, preferred_language: " ")
        expect(user.preferred_language).to eq nil
        expect(user).to be_valid
      end
    end

    describe "confirm" do
      let(:user) { FactoryBot.create(:user) }

      it "requires confirmation" do
        expect(user.confirmed).to be_falsey
        expect(user.confirmation_token).not_to be_nil
      end

      it "confirms users" do
        expect(user.confirmed).to be_falsey
        expect(user.confirm(user.confirmation_token)).to be_truthy
        expect(user.confirmed).to be_truthy
        expect(user.confirmation_token).to be_nil
      end

      it "fails to confirm users" do
        expect(user.confirm("wtfmate")).to be_falsey
        expect(user.confirmed).to be_falsey
        expect(user.confirmation_token).not_to be_nil
      end

      it "is bannable" do
        expect(user.banned?).to be_falsey
        user.banned = true
        user.save
        expect(user.authenticate("testme21")).to eq(false)
        expect(user.banned?).to be_truthy
      end
    end

    describe "update" do
      before :each do
        @user = FactoryBot.create(:user)
        expect(@user.valid?).to be_truthy
      end

      it "requires password and confirmation to match" do
        @user.password_confirmation = "wtf"
        expect(@user.valid?).to be_falsey
        expect(@user.errors.messages[:password_confirmation].include?("doesn't match confirmation")).to be_truthy
      end

      it "requires at least 8 characters for the password" do
        @user.password = "please12"
        @user.password_confirmation = "please12"
        expect(@user.valid?).to be_falsey
        expect(@user.errors.messages[:password].include?("is too short (minimum is 12 characters)")).to be_truthy
      end

      it "makes sure there is at least one letter" do
        @user.password = "1234567890"
        @user.password_confirmation = "1234567890"
        expect(@user.valid?).to be_falsey
        expect(@user.errors.messages[:password].include?("must contain at least one letter")).to be_truthy
      end
    end
  end

  describe "authorized?" do
    let(:user) { FactoryBot.create(:user) }
    let(:organization) { FactoryBot.create(:organization) }
    let(:organization_user) { FactoryBot.create(:organization_user, organization: organization) }
    let(:bike) { FactoryBot.create(:bike_organized, creation_organization: organization) }
    let(:admin) { FactoryBot.create(:superuser) }
    it "returns expected values" do
      expect(user.authorized?(bike)).to be_falsey
      expect(user.authorized?(organization)).to be_falsey
      expect(admin.authorized?(bike)).to be_truthy
      expect(admin.authorized?(organization)).to be_truthy
      expect(bike.ownerships.first.creator.authorized?(bike)).to be_truthy
      expect(organization_user.authorized?(bike)).to be_truthy
      expect(organization_user.authorized?(organization)).to be_truthy
    end
    context "bike_sticker" do
      let(:organization2) { FactoryBot.create(:organization) }
      let(:organization2_member) { FactoryBot.create(:organization_user, organization: organization2) }
      let(:owner) { bike.creator }
      let!(:bike_organization) { FactoryBot.create(:bike_organization, bike: bike, organization: organization2, can_edit_claimed: true) }
      let(:bike_sticker) { FactoryBot.create(:bike_sticker_claimed, bike: bike) }
      it "is truthy for admins and org members and code claimer" do
        # Sanity check bike authorization
        expect(bike.authorized?(user)).to be_falsey
        expect(bike.authorized?(owner)).to be_truthy
        expect(bike.authorized?(organization_user)).to be_truthy
        expect(bike.authorized?(admin)).to be_truthy
        # Check user authorization
        expect(user.authorized?(bike)).to be_falsey
        expect(owner.authorized?(bike)).to be_truthy
        expect(organization_user.authorized?(bike)).to be_truthy
        expect(admin.authorized?(bike)).to be_truthy
        # Check bike code authorization
        expect(user.authorized?(bike_sticker)).to be_falsey
        expect(owner.authorized?(bike_sticker)).to be_truthy
        expect(organization_user.authorized?(bike_sticker)).to be_truthy
        expect(admin.authorized?(bike_sticker)).to be_truthy
      end
    end
  end

  describe "superuser?" do
    let(:user) { User.new }
    it "is true for superuser attribute" do
      expect(user.superuser?).to be_falsey
      expect(user.superuser?(controller_name: "bikes")).to be_falsey
      expect(user.superuser?(controller_name: "bikes", action_name: "edit")).to be_falsey
    end

    context "with superuser" do
      let(:user) { FactoryBot.create(:superuser) }

      it "is truthy" do
        expect(user.superuser?).to be_truthy
        expect(user.superuser?(controller_name: "bikes")).to be_truthy
        expect(user.superuser?(controller_name: "bikes", action_name: "edit")).to be_truthy
      end
    end

    context "with superuser_ability universal" do
      let(:user) { FactoryBot.create(:user_confirmed) }
      let!(:superuser_ability) { FactoryBot.create(:superuser_ability, user: user) }
      it "is truthy" do
        expect(user.reload.superuser?).to be_truthy
        expect(user.superuser?(controller_name: "bikes")).to be_truthy
        expect(user.superuser?(controller_name: "bikes", action_name: "edit")).to be_truthy
      end
    end

    context "with superuser_ability for bikes controller" do
      let(:user) { FactoryBot.create(:user_confirmed) }
      let!(:superuser_ability) { FactoryBot.create(:superuser_ability, user: user, controller_name: "bikes") }

      it "is truthy" do
        expect(user.reload.superuser?).to be_falsey
        expect(user.superuser?(controller_name: "bikes")).to be_truthy
        expect(user.superuser?(controller_name: "bikes", action_name: "edit")).to be_truthy

        superuser_ability.update(action_name: "edit")
        expect(user.reload.superuser?).to be_falsey
        expect(user.superuser?(controller_name: "bikes")).to be_falsey
        expect(user.superuser?(controller_name: "bikes", action_name: "edit")).to be_truthy
      end
    end
  end

  describe "fuzzy finds" do
    before do
      expect(user).to be_present
    end
    context "confirmed user" do
      let(:user) { FactoryBot.create(:user_confirmed, email: "ned@foo.com") }
      context "primary email" do
        it "finds users by email address when the case doesn't match" do
          expect(User.fuzzy_email_find("NeD@fOO.cOM ")).to eq(user)
          expect(User.fuzzy_confirmed_or_unconfirmed_email_find("NeD@fOO.cOM ")).to eq user
        end
      end
      context "secondary email" do
        let(:email) { "another@foo.com" }
        let(:secondary_email) { FactoryBot.create(:user_email, user: user, email: email) }
        it "finds users by secondary email" do
          expect(secondary_email.confirmed?).to be_truthy
          expect(secondary_email.user).to eq user
          expect(user.secondary_emails.include?(email)).to be_truthy
          expect(User.fuzzy_email_find(email)).to eq user
          expect(User.fuzzy_confirmed_or_unconfirmed_email_find(email)).to eq user
        end
      end
    end
    describe "fuzzy_unconfirmed_primary_email_find" do
      let(:user) { FactoryBot.create(:user, email: "ned@foo.com") }
      it "finds user" do
        expect(user.confirmed).to be_falsey
        expect(User.fuzzy_unconfirmed_primary_email_find(" NeD@fOO.com ")).to eq user
        expect(User.fuzzy_confirmed_or_unconfirmed_email_find(" NeD@fOO.com ")).to eq user
      end
    end
  end

  describe "admin text search" do
    context "secondary email partial match" do
      let(:user_email) do
        FactoryBot.create(:user_email,
          email: "urrg@second.org",
          user: FactoryBot.create(:user, name: "FeconDDD"))
      end
      let!(:user) { user_email.user }
      it "finds users, deduping" do
        expect(User.admin_text_search("econd").pluck(:id)).to eq([user.id])
      end
    end
    context "unconfirmed user partial match" do
      let!(:user) { FactoryBot.create(:user, email: "sample-stuff@e.us") }
      it "finds users" do
        expect(user.confirmed).to be_falsey
        expect(User.admin_text_search("sample-stuff@e.us").pluck(:id)).to eq([user.id])
      end
    end
    context "partial match for name" do
      let!(:user) { FactoryBot.create(:user, name: "XYLoPHONE") }
      it "finds user" do
        expect(User.admin_text_search("ylop").pluck(:id)).to eq([user.id])
      end
    end
  end

  describe "secondary_emails" do
    let(:user) { FactoryBot.create(:user_confirmed, email: "cool@stuff.com") }
    let(:user_email) { FactoryBot.create(:user_email, user: user) }
    it "lists the non-primary emails" do
      expect(user_email).to be_present
      expect(user.secondary_emails).to eq([user_email.email])
    end
  end

  describe "unconfirmed_email?" do
    let(:user_email) { FactoryBot.create(:user_email, confirmation_token: "token") }
    let(:user) { user_email.user }
    it "is true only for the user's own unconfirmed address" do
      expect(user.unconfirmed_email?(user_email.email)).to be_truthy
      expect(FactoryBot.create(:user).unconfirmed_email?(user_email.email)).to be_falsey
      user_email.confirm("token")
      expect(user.reload.unconfirmed_email?(user_email.email)).to be_falsey
    end
  end

  describe "set_calculated_attributes" do
    describe "title, urls" do
      it "adds http:// to twitter and website if the url doesn't have it so that the link goes somewhere" do
        user = User.new(show_twitter: true, twitter: "http://somewhere.com", show_website: true, my_bikes_link_target: "somewhere.org")
        user.set_calculated_attributes
        expect(user.mb_link_target).to eq("http://somewhere.org")
      end
      it "does not add http:// to twitter if it's already there" do
        user = User.new(show_twitter: true, twitter: "http://somewhere.com", show_website: true, my_bikes_link_target: "https://something.com")
        user.set_calculated_attributes
        expect(user.my_bikes_hash["link_target"]).to eq("https://something.com")
        expect(user.mb_link_target).to eq("https://something.com")
        expect(user.twitter).to eq("http://somewhere.com")
      end
    end
    it "doesn't let you overwrite usernames" do
      target = "coolname"
      user1 = FactoryBot.create(:user)
      user1.update_attribute :username, target
      expect(user1.reload.username).to eq(target)
      user2 = FactoryBot.create(:user)
      user2.username = "#{target}'"
      expect(user2.save).to be_falsey
      expect(user2.errors.full_messages.to_s).to match("Username has already been taken")
      expect(user2.reload.username).not_to eq(target)
      expect(user1.reload.username).to eq(target)
    end

    it "normalizes username to lowercase and validates uniqueness" do
      user1 = FactoryBot.create(:user, username: "CoolName")
      expect(user1.reload.username).to eq("coolname")

      user2 = FactoryBot.build(:user, username: "COOLNAME")
      expect(user2.valid?).to be_falsey
      expect(user2.errors[:username]).to include("has already been taken")
    end

    it "doesn't reslugify an unchanged username" do
      user = FactoryBot.create(:user)
      user.update_column :username, "-legacy--name"
      user.reload.update(name: "New name")
      expect(user.reload.username).to eq "-legacy--name"
    end
  end

  describe "email and phone" do
    let(:user) { FactoryBot.build(:user, email: "SOMethinG@example.com\n", phone: "77383ddp+83887") }
    before(:each) { user.set_calculated_attributes }

    it "strips the non-digit numbers from the phone input and normalizes the email" do
      expect(user.phone).to eq("77383ddp+83887")
      expect(user.email).to eq("something@example.com")
    end
  end

  describe "updating phone" do
    let(:user) { FactoryBot.create(:user, phone: " ") }
    before { allow_any_instance_of(Integrations::Twilio).to receive(:send_message) { OpenStruct.new(sid: "party") } }
    it "updates general alerts without background processing" do
      user.reload
      expect(user.alert_slugs).to be_blank
      user.update(phone: "6669996666")
      expect(user.alert_slugs).to eq(["phone_waiting_confirmation"])
    end
    context "with phone_verification" do
      before { Flipper.enable(:phone_verification) }
      it "adds user phone, if blank" do
        UserPhoneConfirmationJob.new # Instantiate for stubbing
        stub_const("UserPhoneConfirmationJob::UPDATE_TWILIO", true)
        user.reload
        user.skip_update = false # Manually set, because it's set to be true in perform_create_jobs
        expect(user.user_phones.count).to eq 0
        expect(user.phone).to be_blank
        Sidekiq::Job.clear_all
        Sidekiq::Testing.inline! do
          expect {
            user.update(phone: "6669996666")
          }.to change(Notification, :count).by 1
        end
        user.reload
        expect(user.phone).to eq "6669996666"
        expect(user.user_phones.count).to eq 1
        expect(user.alert_slugs).to eq(["phone_waiting_confirmation"])
        user_phone = user.user_phones.reorder(:created_at).last
        expect(user_phone.phone).to eq "6669996666"
        expect(user_phone.confirmed?).to be_falsey
        expect(user_phone.confirmation_code).to be_present
        expect(user_phone.notifications.count).to eq 1
        expect(user_phone.notifications.last.twilio_sid).to eq "party"

        # And it adds a new phone if updated again
        Sidekiq::Testing.inline! do
          expect {
            user.update(phone: "9996669999")
          }.to change(Notification, :count).by 1
        end
        user.reload
        expect(user.phone).to eq "9996669999"
        expect(user.user_phones.count).to eq 2
        user_phone2 = user.user_phones.reorder(:created_at).last
        expect(user_phone2.phone).to eq "9996669999"
        expect(user_phone2.confirmation_code).to be_present
        expect(user_phone2.confirmed?).to be_falsey
        expect(user_phone2.id).to_not eq user_phone.id
        expect(user_phone2.confirmation_code).to_not eq user_phone.confirmation_code
        expect(user_phone.notifications.count).to eq 1
      end
    end
  end

  describe "updating no_non_theft_notification" do
    let(:organization) { FactoryBot.create(:organization_with_organization_features, :in_nyc, enabled_feature_slugs: ["hot_sheet"]) }
    let!(:hot_sheet_configuration) { FactoryBot.create(:hot_sheet_configuration, organization: organization, is_on: true) }
    let(:user) { FactoryBot.create(:user, notification_newsletters: true) }
    let!(:organization_role) { FactoryBot.create(:organization_role, user: user, organization: organization, hot_sheet_notification: :notification_daily) }
    it "updates and marks all notifications false" do
      expect(user.reload.notification_newsletters).to be_truthy
      expect(user.no_non_theft_notification).to be_falsey
      expect(user.organization_roles.first&.hot_sheet_notification).to eq "notification_daily"
      user.update(no_non_theft_notification: true)
      expect(user.reload.notification_newsletters).to be_falsey
      expect(user.no_non_theft_notification).to be_truthy
      expect(user.organization_roles.first&.hot_sheet_notification).to eq "notification_never"
    end
  end

  describe "bikes" do
    let!(:user) { FactoryBot.create(:user_confirmed) }
    it "returns nil if the user has no bikes" do
      expect(user.bikes).to be_empty
    end
    it "returns the user's bikes if they have any hidden bikes without the hidden bikes" do
      ownership1 = FactoryBot.create(:ownership, owner_email: user.email, creator: user)
      bike1_id = ownership1.bike_id
      expect(ownership1.reload.self_made?).to be_truthy
      expect(ownership1.claimed?).to be_truthy
      ownership2 = FactoryBot.create(:ownership, owner_email: user.email, creator: user)
      bike2_id = ownership2.bike_id
      bike_example = FactoryBot.create(:bike, owner_email: user.email, example: true, creator: user)
      FactoryBot.create(:ownership, owner_email: user.email, example: true, bike: bike_example, creator: user)

      expect(user.bike_ids.include?(ownership1.bike.id)).to be_truthy
      expect(user.bike_ids.include?(ownership2.bike.id)).to be_truthy

      ownership1.bike.update(marked_user_hidden: true)
      expect(ownership1.reload.claimed?).to be_truthy
      expect(ownership1.user_hidden?).to be_truthy
      expect(ownership1.bike.user_hidden?).to be_truthy

      expect(user.reload.bike_ids).to match_array([bike1_id, bike2_id])
      expect(user.bike_ids(false)).to eq([bike2_id])

      # And if the bike is destroyed - it doesn't get returned ever!
      ownership1.bike.destroy
      ownership2.bike.destroy
      expect(user.reload.bike_ids).to eq([])
      expect(user.bike_ids(false)).to eq([])
    end
  end

  describe "generate_username_confirmation_and_auth" do
    it "generates the required tokens" do
      user = FactoryBot.create(:user)
      expect(user.auth_token).to be_present
      expect(user.username).to be_present
      expect(user.confirmation_token).to be_present
      time = Time.at(SecurityTokenizer.token_time(user.auth_token))
      expect(time).to be > Time.current - 1.minutes
    end
    it "haves before create callback" do
      expect(User._create_callbacks.select { |cb| cb.kind.eql?(:before) }.map(&:filter).include?(:generate_username_confirmation_and_auth)).to eq(true)
    end
  end

  describe "generate_username" do
    it "returns a username CredibilityScorer doesn't penalize" do
      expect(CredibilityScorer.suspiscious_handle?(User.generate_username)).to be_falsey
    end
    context "random username contains a bad word" do
      # BadWordCleaner matches substrings, so a random username occasionally does
      before { allow(SecureRandom).to receive(:urlsafe_base64).and_return("Xcumbersome7", "Zpolitely3") }
      it "draws again" do
        expect(User.generate_username).to eq "zpolitely3"
      end
    end
  end

  describe "access_tokens_for_application" do
    it "returns [] if no application" do
      user = User.new
      expect(user.access_tokens_for_application(nil)).to eq([])
    end
    it "returns access tokens for the application" do
      user = FactoryBot.create(:user)
      application = Doorkeeper::Application.new(name: "test", redirect_uri: "https://foo.bar")
      application2 = Doorkeeper::Application.new(name: "other_test", redirect_uri: "https://foo.bar")
      application.owner = user
      application.save
      application2.owner = user
      application2.save
      access_token = Doorkeeper::AccessToken.create(application_id: application.id, resource_owner_id: user.id)
      access_token2 = Doorkeeper::AccessToken.create(application_id: application2.id, resource_owner_id: user.id)
      tokens = user.reload.access_tokens_for_application(application.id)
      expect(tokens.first).to eq(access_token)
      tokens = user.reload.access_tokens_for_application(application2.id)
      expect(tokens.first).to eq(access_token2)
    end
  end

  describe "auth_token_time" do
    let(:user) { FactoryBot.create(:user) }
    context "token_for_password_reset" do
      context "not there" do
        let(:user) { User.new(token_for_password_reset: "c7c3b99a319ac09e2b0080a8s89asd89afsd6734n") }
        it "gets long time ago if not there" do
          expect(user.auth_token_time("token_for_password_reset")).to eq(Time.at(SecurityTokenizer::EARLIEST_TOKEN_TIME))
        end
      end
      it "gets the time" do
        user.update_auth_token("token_for_password_reset")
        user.reload
        expect(user.token_for_password_reset).to be_present
        expect(user.auth_token_time("token_for_password_reset")).to be > Time.current - 2.seconds
        expect(user.auth_token_expired?("token_for_password_reset")).to be_falsey
      end
      it "input time" do
        user = FactoryBot.create(:user)
        user.update_auth_token("token_for_password_reset", (User::AUTH_TOKEN_EXPIRY + 1.minute).ago.to_i)
        expect(user.reload.auth_token_time("token_for_password_reset")).to be < (Time.current - User::AUTH_TOKEN_EXPIRY)
        expect(user.auth_token_expired?("token_for_password_reset")).to be_truthy
      end
    end

    context "magic_link_token" do
      it "gets long time ago if not there" do
        user = User.new(magic_link_token: "c7c3b99a319ac09e2b00-89121981231231331212")
        expect(user.auth_token_time("magic_link_token")).to eq(Time.at(SecurityTokenizer::EARLIEST_TOKEN_TIME))
      end
      it "gets the time" do
        user = User.new
        user.generate_auth_token("magic_link_token")
        expect(user.auth_token_time("magic_link_token")).to be > Time.current - 2.seconds
        expect(user.auth_token_expired?("magic_link_token")).to be_falsey
      end
      it "uses input time, and expires once past the window" do
        user = FactoryBot.create(:user)
        # The token stores whole seconds, so compare against what was passed in rather
        # than a second reading of the clock: that gap is the truncation plus however
        # long the write took, which on a loaded runner overran the old 1 second window
        token_time = 1.minute.ago.to_i
        user.update_auth_token("magic_link_token", token_time)
        expect(user.reload.auth_token_time("magic_link_token")).to eq Time.at(token_time)
        expect(user.auth_token_expired?("magic_link_token")).to be_falsey

        user.update_auth_token("magic_link_token", (User::AUTH_TOKEN_EXPIRY + 1.minute).ago.to_i)
        expect(user.reload.auth_token_expired?("magic_link_token")).to be_truthy
      end
    end
  end

  describe "send_password_reset_email" do
    it "enqueues sending the password reset" do
      user = FactoryBot.create(:user)
      expect {
        expect(user.send_password_reset_email).to be_truthy
      }.to change(EmailJobs::ResetPasswordJob.jobs, :size).by(1)
      expect(user.reload.token_for_password_reset).not_to be_nil
    end

    it "doesn't send another one immediately" do
      user = FactoryBot.create(:user)
      expect(user.send_password_reset_email).to be_truthy
      user.reload
      current_token = user.token_for_password_reset
      expect {
        expect(user.send_password_reset_email).to be_falsey
        expect(user.send_password_reset_email).to be_falsey
      }.to change(EmailJobs::ResetPasswordJob.jobs, :size).by(0)
      user.reload
      expect(user.token_for_password_reset).to eq current_token
    end
  end

  describe "send_magic_link_email" do
    it "enqueues sending the password reset" do
      user = FactoryBot.create(:user)
      expect(user.magic_link_token).to be_nil
      expect {
        user.send_magic_link_email
      }.to change(EmailJobs::MagicLoginLinkJob.jobs, :size).by(1)
      expect(user.reload.magic_link_token).not_to be_nil
    end

    it "doesn't send another one immediately (or alter the token)" do
      user = FactoryBot.create(:user)
      user.send_magic_link_email
      token = user.magic_link_token
      user.send_magic_link_email
      expect {
        user.send_magic_link_email
      }.to change(EmailJobs::MagicLoginLinkJob.jobs, :size).by(0)
      user.reload
      expect(user.magic_link_token).to eq token
    end

    it "resends the unexpired token, and replaces it once past half the expiry" do
      user = FactoryBot.create(:user)
      user.update_auth_token("magic_link_token", 5.minutes.ago.to_i)
      token = user.magic_link_token
      expect {
        user.send_magic_link_email
      }.to change(EmailJobs::MagicLoginLinkJob.jobs, :size).by(1)
      expect(user.reload.magic_link_token).to eq token

      user.update_auth_token("magic_link_token", (Time.current - User::AUTH_TOKEN_EXPIRY / 2 - 1.minute).to_i)
      token = user.magic_link_token
      expect {
        user.send_magic_link_email
      }.to change(EmailJobs::MagicLoginLinkJob.jobs, :size).by(1)
      expect(user.reload.magic_link_token).to_not eq token
    end
  end

  describe "refreshed_magic_link_token" do
    let(:user) { FactoryBot.create(:user) }

    it "generates a token, reuses it while unexpired, replaces it once expired" do
      token = user.refreshed_magic_link_token
      expect(token).to be_present
      expect(user.refreshed_magic_link_token).to eq token
      user.update_auth_token("magic_link_token", (User::AUTH_TOKEN_EXPIRY + 1.minute).ago.to_i)
      expect(user.refreshed_magic_link_token).to_not eq token
    end
  end

  describe "update_last_login" do
    let(:user) { FactoryBot.create(:user) }
    let(:update_time) { Time.current - 3.hours }
    it "updates the last sign in for the user, regardless of whether there are errors" do
      user.update_column :updated_at, update_time
      user.reload
      expect(user.updated_at).to be_within(1.second).of update_time
      expect(user.last_login_at).to be_blank
      expect(user.last_login_ip).to be_blank
      user.password = nil
      user.save
      expect(user.errors).to be_present
      user.update_last_login("127.0.0.1")
      expect(user.errors).to be_present
      user.reload
      expect(user.last_login_at).to be_present
      expect(user.last_login_ip).to be_present
      expect(user.updated_at).to be_within(1.second).of update_time
    end
    context "user is not saved" do
      let(:user) { FactoryBot.build(:user) }
      it "raises an informative error" do
        user.password = nil
        expect {
          user.update_last_login("127.0.0.1")
        }.to raise_error(/password/i)
      end
    end
  end

  describe "friendly_find_id" do
    it "fails with nil" do
      result = User.friendly_find_id("some stuff")
      expect(result).to be_nil
    end
  end

  describe "enabled" do
    let(:user) { User.new }
    let(:superuser) { FactoryBot.create(:superuser) }
    it "is falsey, truthy for superuser" do
      expect(user.enabled?("unstolen_notifications")).to be_falsey
      expect(superuser.enabled?("unstolen_notifications")).to be_truthy
      expect(superuser.enabled?("unstolen_notifications", no_superuser_override: true)).to be_falsey

      expect(superuser.enabled?("invalid feature name")).to be_falsey
    end
  end

  describe "unstolen_notifications enabled?" do
    let(:user) { FactoryBot.create(:user_confirmed) }
    it "is falsey, truthy for superuser" do
      expect(user.enabled?("unstolen_notifications")).to be_falsey
      FactoryBot.create(:superuser_ability, user:)
      expect(user.enabled?("unstolen_notifications")).to be_truthy
    end

    it "returns true for an ambassador" do
      ambassador = FactoryBot.create(:ambassador)
      expect(ambassador.enabled?("unstolen_notifications")).to eq(true)
    end

    context "organization" do
      let(:user) { FactoryBot.create(:organization_user) }
      let(:organization) { user.organizations.first }
      let!(:invoice) { FactoryBot.create(:invoice_paid, amount_due: 0, organization: organization) }
      let!(:organization_feature) { FactoryBot.create(:organization_feature, name: "unstolen notifications", feature_slugs: ["unstolen_notifications"]) }
      it "is true if the organization has that organization feature" do
        expect(user.render_donation_request).to be_nil
        expect(user.enabled?("unstolen_notifications")).to be_falsey

        invoice.update(organization_feature_ids: [organization_feature.id])
        organization.save

        expect(organization.bike_actions?).to be_truthy
        expect(Organization.bike_actions.pluck(:id)).to eq([organization.id])
        expect(user.reload.enabled?("unstolen_notifications")).to be_truthy
      end
    end
  end

  describe "render_donation_request" do
    let(:organization) { FactoryBot.create(:organization, kind: "bike_advocacy") }
    let(:user) { FactoryBot.create(:organization_user, organization: organization) }
    it "is nil" do
      expect(User.new.render_donation_request).to be_nil
    end
    context "user part of a advocacy group" do
      it "is nil" do
        user.reload
        expect(user.render_donation_request).to be_nil
      end
    end
    context "user is part of a police department" do
      let(:organization) { FactoryBot.create(:organization, kind: "law_enforcement") }
      it "is nil" do
        user.reload
        expect(user.render_donation_request).to eq "law_enforcement"
      end
      context "police department with an invoice" do
        before { organization.update_column :is_invoiced, true }
        it "is 'law_enforcement'" do
          user.reload
          expect(user.organizations.invoiced.count).to eq 1
          expect(user.render_donation_request).to be_nil
        end
      end
    end
  end

  describe "paid_organization_registration?" do
    let(:organization) { FactoryBot.create(:organization) }
    let(:user) { FactoryBot.create(:user_confirmed) }
    let!(:bike) { FactoryBot.create(:bike_organized, :with_ownership_claimed, creation_organization: organization, user:) }

    it "is false" do
      expect(User.new.paid_organization_registration?).to be_falsey
      expect(user.reload.paid_organization_registration?).to be_falsey
    end

    context "organization paid money" do
      before { organization.update_column :paid_money, true }

      it "is true" do
        expect(user.reload.paid_organization_registration?).to be_truthy
      end

      # The transfer leaves their ownership behind, organization and all, with only current false
      it "is false once they've transferred it away" do
        BikeServices::OwnershipTransferer.find_or_create(bike, updator: user, new_owner_email: "newowner@example.com")

        expect(user.reload.paid_organization_registration?).to be_falsey
      end

      context "registration isn't the user's" do
        let(:bike) { FactoryBot.create(:bike_organized, :with_ownership_claimed, creation_organization: organization) }

        it "is false" do
          expect(user.reload.paid_organization_registration?).to be_falsey
        end
      end
    end
  end

  describe "donations" do
    let(:user) { FactoryBot.create(:user) }
    it "returns the payment amount" do
      Payment.create(user: user, amount_cents: 200, paid_at: Time.current)
      expect(user.donations).to eq 200
      expect(user.donor?).to be_falsey
      Payment.create(user: user, amount_cents: 800)
      expect(user.donor?).to be_falsey
      Payment.create(user: user, amount_cents: 800, paid_at: Time.current)
      expect(user.donor?).to be_truthy
    end
  end

  describe "userlink" do
    it "is nil" do
      expect(User.new.userlink).to be_nil
    end

    it "returns user path if user show" do
      user = User.new(show_bikes: true, username: "coolstuff")
      expect(user.userlink).to eq("/users/coolstuff")
    end

    it "returns twitter if user twitter" do
      user = User.new(show_bikes: false, username: "coolstuff", twitter: "bikeindex")
      expect(user.userlink).to eq("https://twitter.com/bikeindex")
    end
  end

  describe "additional_emails=" do
    let(:user) { FactoryBot.create(:user_confirmed) }
    before do
      expect(user.user_emails.count).to eq 1
    end
    context "blank" do
      it "does nothing" do
        expect {
          user.additional_emails = " "
          user.save
        }.to change(UserEmail, :count).by 0
        expect(UserEmail.where(user_id: user.id).count).to eq 1
      end
    end
    context "a single email" do
      it "adds the email" do
        expect {
          user.additional_emails = "stuffthings@oooooooooh.com"
          user.save
        }.to change(UserEmail, :count).by 1
        user.reload
        expect(user.user_emails.confirmed.count).to eq 1
        expect(user.user_emails.unconfirmed.count).to eq 1
        expect(user.user_emails.unconfirmed.first.email).to eq "stuffthings@oooooooooh.com"
      end
    end
    context "list with repeats" do
      it "adds the non-duped emails" do
        user.additional_emails = "stuffthings@oooooooooh.com,another_email@cool.com"
        user.save
        user.reload
        expect(UserEmail.unconfirmed.where(user_id: user.id).count).to eq 2
        second_confirmed = UserEmail.where(user_id: user.id, email: "stuffthings@oooooooooh.com").first
        second_confirmed.confirm(second_confirmed.confirmation_token)
        user.reload
        expect(user.user_emails.confirmed.count).to eq 2
        expect(user.user_emails.unconfirmed.count).to eq 1
        expect {
          user.additional_emails = " andAnother@cool.com,stuffthings@oooooooooh.com,another_email@cool.com,lols@stuff.com"
          user.save
        }.to change(UserEmail, :count).by 2
        user.reload
        expect(user.user_emails.confirmed.count).to eq 2
        expect(user.user_emails.where(email: "andanother@cool.com").count).to eq 1
      end
    end
  end

  describe "member_of?" do
    let(:organization) { FactoryBot.create(:organization) }
    context "admin of organization" do
      let(:user) { FactoryBot.create(:organization_admin, organization: organization) }
      it "returns true" do
        expect(user.member_of?(organization)).to be_truthy
        expect(user.member_of?(organization, no_superuser_override: true)).to be_truthy
        expect(user.admin_of?(organization)).to be_truthy
        expect(user.admin_of?(organization, no_superuser_override: true)).to be_truthy
        expect(user.member_of?(nil)).to be_falsey
      end
    end
    context "member of organization" do
      let(:user) { FactoryBot.create(:organization_user, organization: organization) }
      let(:organization_child) { FactoryBot.create(:organization, parent_organization: organization) }
      let!(:user_child) { FactoryBot.create(:organization_user, organization: organization_child) }
      it "returns true" do
        organization.save
        expect(organization.child_organizations).to eq([organization_child])
        expect(user.member_of?(organization)).to be_truthy
        expect(user.member_of?(organization_child)).to be_falsey
        expect(user.authorized?(organization)).to be_truthy
        expect(user.authorized?(organization_child)).to be_falsey
        # And also check child
        expect(user_child.member_of?(organization)).to be_falsey
        expect(user_child.member_of?(organization_child)).to be_truthy
        expect(user_child.authorized?(organization)).to be_falsey
        expect(user_child.authorized?(organization_child)).to be_truthy
      end
    end
    context "superadmin" do
      let(:user) { FactoryBot.create(:superuser) }
      it "returns true" do
        expect(user.member_of?(organization)).to be_truthy
        expect(user.member_of?(organization, no_superuser_override: true)).to be_falsey
        expect(user.admin_of?(organization)).to be_truthy
        expect(user.admin_of?(organization, no_superuser_override: true)).to be_falsey
      end
    end
    context "incorrect searching" do
      let(:user) { FactoryBot.create(:organization_admin, organization: organization) }
      context "non-member" do
        let(:other_organization) { FactoryBot.create(:organization) }
        it "returns false" do
          expect(other_organization).to be_present
          expect(user.member_of?(other_organization)).to be_falsey
        end
      end
      context "no organization" do
        it "returns false" do
          expect(user.member_of?(nil)).to be_falsey
        end
      end
    end
  end

  describe "ambassador?" do
    it "returns true if the user has any ambassadorship" do
      user = FactoryBot.create(:ambassador)
      user.organization_roles << FactoryBot.create(:organization_role_claimed, user: user)
      user.save

      expect(user).to be_ambassador
    end

    it "returns false if the user has no ambassadorships" do
      user = FactoryBot.create(:organization_user)
      expect(user).to_not be_ambassador
    end
  end

  describe "looks_like_spam?" do
    let(:user) { User.new }
    it "is false without the honeypot" do
      expect(user.looks_like_spam?).to be_falsey
    end
    context "with the additional honeypot filled" do
      let(:user) { User.new(additional: "http://spam.example.com") }
      it "is true" do
        expect(user.looks_like_spam?).to be_truthy
      end
    end
  end

  describe "can_create_listing?" do
    let(:user) { FactoryBot.create(:user_confirmed) }
    context "superuser" do
      let(:user) { FactoryBot.create(:superuser) }
      it "returns true" do
        expect(user.can_create_listing?).to be_truthy
      end
    end
    context "member" do
      let!(:membership) { FactoryBot.create(:membership, user:) }
      it "returns true" do
        expect(user.can_create_listing?).to be_truthy
      end
    end
  end

  describe "admin_of?" do
    let(:organization) { FactoryBot.create(:organization) }
    context "admin of organization" do
      let(:user) { FactoryBot.create(:organization_admin, organization: organization) }
      it "returns true" do
        expect(user.admin_of?(organization)).to be_truthy
      end
    end
    context "member of organization" do
      let(:user) { FactoryBot.create(:organization_user, organization: organization) }
      it "returns true" do
        expect(user.admin_of?(organization)).to be_falsey
      end
    end
    context "superadmin" do
      let(:user) { FactoryBot.create(:superuser) }
      it "returns true" do
        expect(user.admin_of?(organization)).to be_truthy
      end
    end
    context "incorrect searching" do
      let(:user) { FactoryBot.create(:organization_admin, organization: organization) }
      context "non-member" do
        let(:other_organization) { FactoryBot.create(:organization) }
        it "returns false" do
          expect(other_organization).to be_present
          expect(user.admin_of?(other_organization)).to be_falsey
        end
      end
      context "no organization" do
        it "returns false" do
          expect(user.admin_of?(nil)).to be_falsey
        end
      end
    end
  end

  describe "find_or_build_address_record" do
    let(:user) { FactoryBot.build(:user) }
    let(:country) { Country.united_states }

    context "when user has no address_record" do
      it "creates a new AddressRecord" do
        expect(user.address_record).to be_nil

        address_record = user.find_or_build_address_record

        expect(address_record).to be_a(AddressRecord)
        expect(address_record.persisted?).to be_falsey
        expect(address_record.user_id).to eq(user.id)
        expect(address_record.kind).to eq("user")
        expect(address_record.country_id).to be_nil
      end

      it "creates a new AddressRecord with country_id" do
        address_record = user.find_or_build_address_record(country_id: country.id)

        expect(address_record).to be_a(AddressRecord)
        expect(address_record.persisted?).to be_falsey
        expect(address_record.user_id).to eq(user.id)
        expect(address_record.kind).to eq("user")
        expect(address_record.country_id).to eq(country.id)
      end
    end

    context "when user has an existing address_record" do
      let(:user) { FactoryBot.create(:user, :with_address_record) }

      it "returns the existing address_record" do
        expect(user.reload.address_record_id).to be_present
        expect(user.find_or_build_address_record.id).to eq user.address_record_id
      end
    end

    context "when user has an orphaned address_record" do
      let(:user) { FactoryBot.create(:user) }
      let!(:address_record) { FactoryBot.create(:address_record, user_id: user.id, kind: :user) }

      it "finds the existing orphaned address_record" do
        expect(user.reload.address_record_id).to be_blank
        expect(user.find_or_build_address_record.id).to eq address_record.id
        expect(user.reload.address_record_id).to eq address_record.id
      end
    end

    context "when user has an address_record not for themselves" do
      let(:user) { FactoryBot.create(:user) }
      let!(:address_record) { FactoryBot.create(:address_record, user_id: user.id, kind: :ownership) }

      it "finds the existing orphaned address_record" do
        expect(user.reload.address_record_id).to be_blank

        expect(user.find_or_build_address_record.id).to be_blank
        expect(user.reload.address_record_id).to be_blank
      end
    end
  end
end
