# frozen_string_literal: true

module Pages
  module Org
    module EmailSettings
      # The preview shows the saved email, so editing the body swaps it for a note (org--email-settings).
      # mail_snippet is nil for the kinds that can't be customized directly
      class Component < ApplicationComponent
        def initialize(organization:, kind:, mail_snippet:, viewable:, impound_claim: nil)
          @organization = organization
          @kind = kind
          @mail_snippet = mail_snippet
          @viewable = viewable
          @impound_claim = impound_claim
        end

        private

        def stolen_message? = @kind == "organization_stolen_message"

        def impound_claim_kind? = @kind.match?(/impound_claim/)

        def created_at = stolen_message? ? @mail_snippet.content_added_at : @mail_snippet.created_at

        def organization_id = @organization.to_param
      end
    end
  end
end
