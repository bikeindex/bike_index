# frozen_string_literal: true

module Emails
  module PosRegistrationMerged
    class Component < ApplicationComponent
      def initialize(pos_registration_match:)
        @pos_bike = pos_registration_match.pos_bike
        @pos_bike_before_merge = pos_registration_match.pos_bike_before_merge
      end

      private

      def bike_type = @pos_bike_before_merge.type

      def bike_title = @pos_bike_before_merge.title_string

      def shop_name = @pos_bike.creation_organization&.short_name
    end
  end
end
