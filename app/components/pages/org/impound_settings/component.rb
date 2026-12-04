# frozen_string_literal: true

module Pages
  module Org
    module ImpoundSettings
      # The ID prefix field previews the next record's ID as it's edited, and the previous
      # prefixes fill it in (org--impound-settings)
      class Component < ApplicationComponent
        def initialize(organization:, current_user:, impound_configuration:)
          @organization = organization
          @current_user = current_user
          @impound_configuration = impound_configuration
        end

        private

        def next_ids = @next_ids ||= @impound_configuration.next_display_id_integers

        def saved_prefix = @impound_configuration.display_id_prefix_was.to_s

        def other_prefixes = (next_ids.keys | [""]) - [saved_prefix]

        def next_id = "#{@impound_configuration.display_id_prefix}#{@impound_configuration.calculated_display_id_next_integer(next_ids)}"
      end
    end
  end
end
