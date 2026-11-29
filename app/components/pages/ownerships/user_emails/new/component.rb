# frozen_string_literal: true

module Pages
  module Ownerships
    module UserEmails
      module New
        class Component < ApplicationComponent
          # other_account: the address has an account of its own, which confirming merges in
          def initialize(ownership:, bike:, current_user:, other_account: false)
            @ownership = ownership
            @bike = bike
            @current_user = current_user
            @other_account = other_account
          end

          private

          def bike_type = @bike.type

          def email = @ownership.owner_email
        end
      end
    end
  end
end
