# frozen_string_literal: true

module EmailJobs
  class NewsletterJob < ApplicationJob
    include Sidekiq::IterableJob

    sidekiq_options queue: "low_priority"

    def build_enumerator(mail_snippet_id, skip_mailchimp_subscribed = false, cursor:)
      @mail_snippet = MailSnippet.newsletter.find(mail_snippet_id)

      active_record_batches_enumerator(users_to_send(skip_mailchimp_subscribed), cursor:)
    end

    # A send mostly waits on Postmark, so each goes out in its own job, in parallel
    def each_iteration(users, *)
      notification_ids = users.map { it.notifications.newsletter.find_or_create_by(notifiable: @mail_snippet).id }
      EmailJobs::NewsletterDeliveryJob.perform_bulk(notification_ids.zip)
    end

    private

    def users_to_send(skip_mailchimp_subscribed)
      users = User.confirmed.valid_only.where(notification_newsletters: true)
        .where.not(id: Notification.settled.newsletter.where(notifiable: @mail_snippet).select(:user_id))
      return users unless skip_mailchimp_subscribed

      users.where.not(id: MailchimpDatum.subscribed.with_user.select(:user_id))
    end
  end
end
