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
        end
      end
    end
  end
end
