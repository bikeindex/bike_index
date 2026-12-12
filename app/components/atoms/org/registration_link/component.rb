# frozen_string_literal: true

module Atoms
  module Org
    module RegistrationLink
      # The organization's public registration link, to copy, and its QR code
      class Component < ApplicationComponent
        # qr_code_description: where to print the code, in place of the default's flyers and bike parking
        def initialize(organization:, qr_code_description: nil)
          @organization = organization
          @qr_code_description = qr_code_description
        end

        private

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
      end
    end
  end
end
