# frozen_string_literal: true

module Pages
  module Ownerships
    module UserEmails
      module New
        class Component < ApplicationComponent
          def initialize(ownership:, bike:, current_user:)
            @ownership = ownership
            @bike = bike
            @current_user = current_user
          end

          private

          def bike_type = @bike.type

          def email = @ownership.owner_email

          def pending? = @current_user.user_emails.unconfirmed.where(email:).any?

          # An account of its own, which confirming the address merges in
          def other_account? = User.merged_by_adding_email(email, user_id: @current_user.id).present?
        end
      end
    end
  end
end
