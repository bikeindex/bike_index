# frozen_string_literal: true

module Pages
  module LandingPages
    module AscendSetup
      # has_shop: the visitor is signed in to a shop organization, which finishes creating the account
      # Ascend's own menu, button and field names (Reports, Execute, Delivery, Report Parameters…) are
      # what shops look for on screen, so translations keep them as Ascend shows them
      class Component < ApplicationComponent
        SECTION_CLASSES = SharedBlocks::Marketing::Wrapper::Component::CONTAINER_CLASSES
        MUTED = Pages::LandingPages::ForBikeShops::Component::MUTED
        HEADING_CLASSES = Pages::LandingPages::ForBikeShops::Component::HEADING_CLASSES
        SHOPS_EMAIL = Pages::LandingPages::Ascend::Component::SHOPS_EMAIL
        RUN_A_QUERY_URL = "https://help.ascendrms.com/263268-reporting/run-a-custom-query"
        FTP_PORT = "20"
        FTP_HOST = "ftp://ascendftp.bikeindex.org:#{FTP_PORT}"
        FTP_LOGIN = "ascendftp"
        OPT_OUT_SKU = "NO BIKE INDEX"
        DO_NOT_REGISTER = "Bike Index Do Not Register"

        # <<StartDate>> and <<EndDate>> are Ascend date prompts, which the nightly delivery fills with Today.
        # FinishDate has a time, so EndDate's whole day is everything before the next midnight
        SALES_FEED_QUERY = <<~SQL
          WITH Idx AS
          (
          SELECT Si.SalesID
          FROM Sales S
          JOIN SalesItems Si ON S.ID=Si.SalesID
          JOIN Products P ON Si.ProductID=P.ID
          WHERE S.Hide=0
          AND S.Quote=0
          AND Si.Hide=0
          AND S.FinishDate IS NOT NULL
          AND Si.Quantity > 0
          AND P.[Store UPC]='#{OPT_OUT_SKU}'
          ),
          Bik AS
          (
          SELECT Categories.ID
          FROM Categories
          WHERE Categories.Topic='Bikes'
          UNION
          SELECT C1.ID
          FROM Categories C1
          JOIN Categories C2 ON C1.TopParentID=C2.ID
          WHERE C2.Topic='Bikes'
          )
          SELECT  [Sale Date]= S.FinishDate
                  ,[Sale ID]= S.ID
                  ,[Product Description]= P.Description
                  ,[Vendor]= V.Name
                  ,[Brand]= P.Brand
                  ,[Color]= P.Color
                  ,[Size]= P.Size
                  ,[Serial Number]= Sn.SerialNo
                  ,[Customer Last Name]= C.LastName
                  ,[Customer First Name]= C.FirstName
                  ,[Customer Email]= C.Email
          FROM Sales S
          JOIN SalesItems Si ON S.ID=Si.SalesID
          JOIN Products P ON Si.ProductID=P.ID
          CROSS APPLY
          (
          SELECT TOP 1 V.Name
          FROM VendorProducts Vp
          JOIN Vendors V ON V.ID=Vp.VendorID
          WHERE Vp.ProductID=P.ID
          AND Vp.Hide=0
          AND V.Hide=0
          ORDER BY V.Name
          ) V
          LEFT JOIN Customers C ON S.CustomerID=C.ID
          LEFT JOIN SerialNos Sn ON Si.SerialID=Sn.ID
          WHERE S.Hide=0
          AND S.Quote=0
          AND S.FinishDate >= <<StartDate>>
          AND S.FinishDate < DATEADD(day, 1, <<EndDate>>)
          AND Si.Hide=0
          AND Si.Quantity > 0
          AND P.TopicID IN (SELECT ID FROM Bik)
          AND S.ID NOT IN (SELECT SalesID FROM Idx)
          AND C.EMail IS NOT NULL
          AND C.EMail <> ''
          ORDER BY [Sale Date]
        SQL

        def initialize(has_shop: false)
          @has_shop = has_shop
        end

        private

        def step_number(number)
          tag.span(number_display(number), aria: {hidden: true},
            class: "tw:flex tw:size-11 tw:shrink-0 tw:items-center tw:justify-center tw:rounded-full tw:bg-blue-600 tw:text-lg tw:text-white #{HEADING_CLASSES}")
        end

        def delivery_settings
          [[translation(".time"), translation(".time_value")],
            [translation(".recurrence"), translation(".recurrence_value")],
            [translation(".delivery_method"), translation(".delivery_method_value")],
            [translation(".host_address"), copyable(FTP_HOST, translation(".copy_host_address"))],
            [translation(".protocol"), translation(".protocol_value")],
            [translation(".port"), FTP_PORT],
            [translation(".login"), copyable(FTP_LOGIN, translation(".copy_login"))],
            [translation(".password"), translation(".password_value")],
            [translation(".email"), translation(".email_value")],
            [translation(".report_parameters"), translation(".report_parameters_value")]]
        end

        def copyable(value, label) = render(Atoms::CopyableCode::Component.new(value:, label:))

        def run_a_query_link = link_to(translation(".run_a_custom_query"), RUN_A_QUERY_URL, class: "twlink", target: "_blank", rel: "noopener")

        def help_items
          [[translation(".no_sql_query_icon"), translation(".no_sql_query_icon_body_html", guide_link: run_a_query_link)],
            [translation(".bikes_missing"), translation(".bikes_missing_body_html")],
            [translation(".nothing_arrived"), translation(".nothing_arrived_body_html")],
            [translation(".questions"), translation(".questions_body_html", email_link: mail_to(SHOPS_EMAIL, SHOPS_EMAIL, class: "twlink"),
              overview_link: link_to(translation(".ascend_overview"), ascend_path, class: "twlink"))]]
        end

        def opt_out_fields
          [[translation(".description"), DO_NOT_REGISTER],
            [translation(".sku"), OPT_OUT_SKU],
            [translation(".category"), translation(".category_value")],
            [translation(".cost_and_msrp"), "$0.00"],
            [translation(".non_inventory"), translation(".checked")],
            [translation(".ecommerce"), translation(".unchecked")]]
        end
      end
    end
  end
end
