# frozen_string_literal: true

module Emails
  module SuspiciousDuplicate
    class Component < ApplicationComponent
      def initialize(bike:)
        @bike = bike
      end

      private

      def bike_type = @bike.type

      def bike_title = @bike.title_string
    end
  end
end
