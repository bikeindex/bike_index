# frozen_string_literal: true

module EmailJobs
  class NewsletterJob < ApplicationJob
    include Sidekiq::IterableJob

    # A send mostly waits on Postmark, so this many jobs send in parallel
    PARTITIONS = 5

    sidekiq_options queue: "low_priority"

    def build_enumerator(mail_snippet_id, skip_mailchimp_subscribed = false, start_id = nil, finish_id = nil, cursor:)
      @mail_snippet = MailSnippet.newsletter.find(mail_snippet_id)
      users = users_to_send(skip_mailchimp_subscribed)

      if finish_id.nil?
        self.class.perform_bulk(id_ranges(users).map { [mail_snippet_id, skip_mailchimp_subscribed, it.begin, it.end] })
        return
      end

      active_record_records_enumerator(users, cursor: cursor || start_id, finish: finish_id)
    end

    def each_iteration(user, *)
      notification = user.notifications.newsletter.find_or_create_by(notifiable: @mail_snippet)

      Notifications::Deliver.track_email(notification) do
        CustomerMailer.newsletter(user:, mail_snippet: @mail_snippet).deliver_now
      end
    end

    private

    def id_ranges(users)
      first_id, last_id = users.pick(Arel.sql("MIN(users.id)"), Arel.sql("MAX(users.id)"))
      return [] if first_id.nil?

      step = (last_id - first_id) / PARTITIONS + 1
      (first_id..last_id).step(step).map { it..[it + step - 1, last_id].min }
    end

    def users_to_send(skip_mailchimp_subscribed)
      users = User.confirmed.valid_only.where(notification_newsletters: true)
        .where.not(id: Notification.settled.newsletter.where(notifiable: @mail_snippet).select(:user_id))
      return users unless skip_mailchimp_subscribed

      users.where.not(id: MailchimpDatum.subscribed.with_user.select(:user_id))
    end
  end
end
