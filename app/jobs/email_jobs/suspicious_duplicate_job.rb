# frozen_string_literal: true

module EmailJobs
  class SuspiciousDuplicateJob < ApplicationJob
    sidekiq_options queue: "notify", retry: 3

    def perform(suspicious_duplicate_id)
      return if skip_job?

      with_redlock(suspicious_duplicate_id) do
        suspicious_duplicate = SuspiciousDuplicate.find_by_id(suspicious_duplicate_id)
        bike = suspicious_duplicate&.bike
        # Who it was with when it was confirmed, who may have no account
        email = suspicious_duplicate&.evidence&.dig("email")
        next if email.blank?

        notification = Notification.suspicious_duplicate.where(notifiable: suspicious_duplicate)
          .first_or_create(user: suspicious_duplicate.user, message_channel_target: email, bike_id: bike.id)
        Notifications::Deliver.track_email(notification) do
          CustomerMailer.suspicious_duplicate_email(bike, email, suspicious_duplicate.user).deliver_now
        end
      end
    end
  end
end
