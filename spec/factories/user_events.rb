FactoryBot.define do
  factory :user_event do
    kind { :registration_view }
    user { FactoryBot.create(:user_confirmed) }
    organization { FactoryBot.create(:organization) }
  end
end
