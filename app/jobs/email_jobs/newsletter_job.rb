# frozen_string_literal: true

module EmailJobs
  class NewsletterJob < ApplicationJob
    include Sidekiq::IterableJob

    # Sidekiq's 10 threads leave 10 of the 20 database connections free
    DELIVERY_THREADS = 5

    sidekiq_options queue: "low_priority"

    def build_enumerator(mail_snippet_id, skip_mailchimp_subscribed = false, cursor:)
      @mail_snippet = MailSnippet.newsletter.find(mail_snippet_id)

      active_record_batches_enumerator(users_to_send(skip_mailchimp_subscribed), cursor:, batch_size: DELIVERY_THREADS)
    end

    # A send mostly waits on Postmark, so a batch's go out at once
    def each_iteration(users, *)
      users.map { |user| Thread.new { Rails.application.executor.wrap { deliver(user) } } }.each(&:join)
    end

    private

    def deliver(user)
      notification = user.notifications.newsletter.find_or_create_by(notifiable: @mail_snippet)

      Notifications::Deliver.track_email(notification) do
        CustomerMailer.newsletter(user:, mail_snippet: @mail_snippet).deliver_now
      end
    end

    def users_to_send(skip_mailchimp_subscribed)
      users = User.confirmed.valid_only.where(notification_newsletters: true)
        .where.not(id: Notification.settled.newsletter.where(notifiable: @mail_snippet).select(:user_id))
      return users unless skip_mailchimp_subscribed

      users.where.not(id: MailchimpDatum.subscribed.with_user.select(:user_id))
    end
  end
end
