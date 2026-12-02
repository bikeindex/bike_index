# frozen_string_literal: true

module EmailJobs
  class SuspiciousDuplicateJob < ApplicationJob
    sidekiq_options queue: "notify", retry: 3

    def perform(suspicious_duplicate_id)
      return if skip_job?

      with_redlock(suspicious_duplicate_id) do
        suspicious_duplicate = SuspiciousDuplicate.find_by_id(suspicious_duplicate_id)
        ownership = suspicious_duplicate&.bike&.current_ownership
        email = ownership&.user&.email || ownership&.owner_email
        next if email.blank?

        notification = Notification.suspicious_duplicate.where(notifiable: suspicious_duplicate, message_channel_target: email)
          .first_or_create(user: ownership.user, bike_id: suspicious_duplicate.bike_id)
        Notifications::Deliver.track_email(notification) do
          CustomerMailer.suspicious_duplicate_email(suspicious_duplicate, email, ownership.user).deliver_now
        end
      end
    end
  end
end
