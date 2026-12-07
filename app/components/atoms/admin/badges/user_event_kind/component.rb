# frozen_string_literal: true

module Atoms
  module Admin
    module Badges
      module UserEventKind
        class Component < ApplicationComponent
          COLORS = {
            "registration_view" => :notice,
            "sticker_scan" => :purple,
            "hot_sheet_view" => :cyan,
            "out_of_organization_phone_reveal" => :orange
          }.freeze

          DESCRIPTIONS = {
            "registration_view" => "An org member opened a registration's page, other than by scanning its sticker",
            "sticker_scan" => "An org member scanned a sticker",
            "hot_sheet_view" => "An org member opened the hot sheet",
            "out_of_organization_phone_reveal" => "An org member clicked \"Show phone\" on a registration that isn't their organization's"
          }.freeze

          def initialize(kind:)
            @kind = kind
          end

          def call
            safe_join([
              render(UI::Badge::Component.new(text: UserEvent.kind_humanized(@kind), color: COLORS[@kind], size: :sm)),
              render(UI::Tooltip::Component.new(text: description))
            ], " ")
          end

          private

          def description = "#{DESCRIPTIONS[@kind]}#{" (deduped within #{CreateUserEventJob::DEDUPE_PERIOD.inspect})" if CreateUserEventJob::DEDUPED_KINDS.include?(@kind)}"
        end
      end
    end
  end
end
