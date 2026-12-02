# frozen_string_literal: true

module Atoms
  module CopyableCode
    class Component < ApplicationComponent
      strip_trailing_whitespace

      # large: bigger text, spanning its container's width
      def initialize(value:, label:, large: false)
        @value = value
        @label = label
        @large = large
      end

      private

      def wrapper_width = @large ? "tw:grid tw:w-full" : "tw:inline-grid tw:max-w-full"

      def code_size = @large ? "tw:px-3 tw:py-2 tw:text-base" : "tw:px-2 tw:py-0.5 tw:text-xs"
    end
  end
end
