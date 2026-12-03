# frozen_string_literal: true

module Pages
  module Org
    module Info
      module Show
        # Every member's overview of the organization, and where its new admin lands after signing up.
        # return_to: where they were headed before signing up, e.g. connecting Lightspeed
        class Component < ApplicationComponent
          def initialize(organization:, current_user:, return_to: nil)
            @organization = organization
            @current_user = current_user
            @return_to = return_to
          end

          def before_render
            # limit, so a big organization doesn't count every row to learn it has 3
            @few_registrations = @organization.bikes.limit(3).count < 3
            # Roles rather than users, so an invite that hasn't been accepted counts
            @few_members = @organization.organization_roles.limit(3).count < 3
          end

          private

          def organization_id = @organization.to_param

          def admin? = @current_user.admin_of?(@organization)

          def registration_url = register_organization_url(@organization)

          def qr_code_path = register_organization_path(@organization, format: :png)

          # Inline, as the PNG endpoint draws a 1200px image uncached on every request
          def qr_code_svg
            qr_code = RQRCode::QRCode.new(registration_url)
            size = qr_code.qrcode.module_count
            tag.svg(qr_code.as_svg(standalone: false, use_path: true, module_size: 1).html_safe,
              viewBox: "0 0 #{size} #{size}", "shape-rendering": "crispEdges", class: "tw:size-35 tw:bg-white",
              role: "img", aria: {label: translation(".qr_code_alt")})
          end

          # is_invoiced? rather than paid_money?, which a $0 invoice - the usual endless one - leaves false
          def invoiced? = @organization.is_invoiced?

          def next_invoice_due_at = @organization.current_invoices.not_endless.minimum(:subscription_end_at)

          def endless_invoice? = @organization.current_invoices.endless.any?

          def new_passwordless_user? = @current_user.passwordless_user? && @current_user.created_at > 1.hour.ago
        end
      end
    end
  end
end
