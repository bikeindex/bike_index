# frozen_string_literal: true

module EmailJobs
  class NewsletterDeliveryJob < ApplicationJob
    sidekiq_options queue: "low_priority"

    def perform(notification_id)
      notification = Notification.newsletter.find_by(id: notification_id)
      return if notification.blank?

      Notifications::Deliver.track_email(notification) do
        CustomerMailer.newsletter(user: notification.user, mail_snippet: notification.notifiable).deliver_now
      end
    end
  end
end
