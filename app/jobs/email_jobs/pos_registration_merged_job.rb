# frozen_string_literal: true

module EmailJobs
  class PosRegistrationMergedJob < ApplicationJob
    sidekiq_options queue: "notify", retry: 3

    def perform(pos_registration_match_id)
      return if skip_job?

      with_redlock(pos_registration_match_id) do
        match = PosRegistrationMatch.find_by_id(pos_registration_match_id)
        email = match&.merged_from_email
        # The email names the shop's registration, which may have been really deleted since
        next unless email.present? && match.pos_bike.present?

        # The email may have an account, which may have asked for no email but theft alerts
        user = User.fuzzy_email_find(email)
        next if user&.no_non_theft_notification

        notification = Notification.pos_registration_merged.where(notifiable: match, message_channel_target: email)
          .first_or_create(user:, bike_id: match.pos_bike_id)
        Notifications::Deliver.track_email(notification) do
          CustomerMailer.pos_registration_merged_email(match, email, user).deliver_now
        end
      end
    end
  end
end
