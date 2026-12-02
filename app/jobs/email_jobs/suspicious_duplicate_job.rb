# frozen_string_literal: true

module EmailJobs
  class SuspiciousDuplicateJob < ApplicationJob
    sidekiq_options queue: "notify", retry: 3

    def perform(suspicious_duplicate_id)
      return if skip_job?

      with_redlock(suspicious_duplicate_id) do
        suspicious_duplicate = SuspiciousDuplicate.find_by_id(suspicious_duplicate_id)
        bike = suspicious_duplicate&.bike
        email = bike&.user&.email || bike&.owner_email
        next if email.blank?

        notification = Notification.suspicious_duplicate.where(notifiable: suspicious_duplicate, message_channel_target: email)
          .first_or_create(user: bike.user, bike_id: bike.id)
        Notifications::Deliver.track_email(notification) do
          CustomerMailer.suspicious_duplicate_email(bike, email, bike.user).deliver_now
        end
      end
    end
  end
end
