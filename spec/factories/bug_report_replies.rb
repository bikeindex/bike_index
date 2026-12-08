FactoryBot.define do
  factory :bug_report_reply do
    bug_report { FactoryBot.create(:bug_report) }
    kind { :inbound }
    email { bug_report.email }
    body { "Still broken" }

    factory :bug_report_reply_outbound do
      kind { :outbound }
      body { "Fixed, thanks" }
      notification do
        Notification.create!(kind: :bug_report_reply, notifiable: bug_report, user: FactoryBot.create(:superuser),
          message_channel_target: bug_report.email)
      end
    end
  end
end
