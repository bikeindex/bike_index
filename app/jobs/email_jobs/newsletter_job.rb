# frozen_string_literal: true

module EmailJobs
  class NewsletterJob < ApplicationJob
    include Sidekiq::IterableJob

    sidekiq_options queue: "low_priority", retry: 1

    def build_enumerator(mail_snippet_id, cursor:)
      @mail_snippet = MailSnippet.newsletter.find(mail_snippet_id)

      active_record_records_enumerator(users_to_send, cursor:)
    end

    def each_iteration(user, *)
      notification = user.notifications.newsletter.find_or_create_by(notifiable: @mail_snippet)

      Notifications::Deliver.track_email(notification) do
        CustomerMailer.newsletter(user:, mail_snippet: @mail_snippet).deliver_now
      end
    end

    private

    def users_to_send
      User.confirmed.valid_only.where(notification_newsletters: true)
        .where.not(id: Notification.settled.newsletter.where(notifiable: @mail_snippet).select(:user_id))
    end
  end
end
