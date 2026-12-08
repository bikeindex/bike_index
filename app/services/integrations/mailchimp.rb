module Integrations
  class Mailchimp
    API_KEY = ENV["MAILCHIMP_KEY"]
    API_URL = "https://us6.api.mailchimp.com/3.0/"

    LISTS = {
      organization: "b675299293",
      individual: "180a1141a4"
    }

    attr_accessor :total_items # For paginated lookups

    def self.list_id(str)
      LISTS[str&.to_sym]
    end

    def get_tags(list)
      result = get("lists/#{self.class.list_id(list)}/tag-search")
      @total_items = result["total_items"]
      without_links(result["tags"])
    end

    def get_merge_fields(list)
      without_links(get("lists/#{self.class.list_id(list)}/merge-fields", count: 1000)["merge_fields"])
    end

    def get_interest_categories(list)
      without_links(get("lists/#{self.class.list_id(list)}/interest-categories")["categories"])
    end

    # requires a interest_category mailchimp_value
    def get_interests(mailchimp_value)
      path = "lists/#{self.class.list_id(mailchimp_value.list)}/interest-categories/#{mailchimp_value.mailchimp_id}/interests"
      without_links(get(path)["interests"])
    end

    def get_members(list, page:, count:)
      result = get("lists/#{self.class.list_id(list)}/members", offset: count * page, count:)
      @total_items = result["total_items"]
      without_links(result["members"])
    end

    def get_member(mailchimp_datum, list = nil)
      get(member_path(mailchimp_datum, list || mailchimp_datum.lists.first))
    rescue Faraday::ResourceNotFound
      nil
    end

    def update_member(mailchimp_datum, list)
      connection.put(member_path(mailchimp_datum, list), member_update_hash(mailchimp_datum, list))
        .body.except("_links")
    rescue Faraday::BadRequestError => e
      detail = e.response_body["detail"]
      raise unless detail&.match?(/looks fake/i)

      {"error" => detail}
    end

    def member_update_hash(mailchimp_datum, list)
      {
        email_address: mailchimp_datum.email,
        full_name: mailchimp_datum.full_name,
        status_if_new: mailchimp_datum.mailchimp_status,
        merge_fields: mailchimp_datum.mailchimp_merge_fields(list),
        interests: mailchimp_datum.mailchimp_interests(list)
      }
    end

    def update_member_tags(mailchimp_datum, list)
      connection.post("#{member_path(mailchimp_datum, list)}/tags", {tags: mailchimp_datum.mailchimp_tags(list)})
        .success?
    end

    def archive_member(mailchimp_datum, list)
      connection.delete(member_path(mailchimp_datum, list))
    rescue Faraday::ResourceNotFound
      nil
    end

    # Lists are called "Audiences" outside of the API
    def get_lists
      get("lists")["lists"].map { |l| l.slice("id", "name") }
    end

    private

    def get(path, params = {})
      connection.get(path, params).body
    end

    def member_path(mailchimp_datum, list)
      "lists/#{self.class.list_id(list)}/members/#{mailchimp_datum.subscriber_hash}"
    end

    def without_links(items)
      items.map { |l| l.except("_links") }
    end

    def connection
      @connection ||= Faraday.new(url: API_URL) do |conn|
        conn.request :authorization, :basic, "user", API_KEY
        conn.request :json
        conn.response :raise_error
        conn.response :json, content_type: /\bjson$/
        conn.options.timeout = 120
      end
    end
  end
end
