# frozen_string_literal: true

module LlmClients
  # Base class for all LLM client adapters
  class BaseClient
    attr_reader :api_key, :connection

    def initialize(api_key: nil)
      @api_key = api_key || default_api_key
      @connection = build_connection
    end

    def chat(messages, **options)
      raise NotImplementedError, "Subclasses must implement #chat"
    end

    def available?
      api_key.present?
    end

    def provider_name
      raise NotImplementedError, "Subclasses must implement #provider_name"
    end

    protected

    def default_api_key
      raise NotImplementedError, "Subclasses must implement #default_api_key"
    end

    def base_url
      raise NotImplementedError, "Subclasses must implement #base_url"
    end

    def build_connection
      Faraday.new(url: base_url) do |conn|
        conn.request :json
        conn.response :json
        conn.request :retry, max: 2, interval: 0.5
        conn.adapter Faraday.default_adapter
        configure_auth(conn)
      end
    end

    def configure_auth(conn)
      conn.headers['Authorization'] = "Bearer #{api_key}"
    end

    def format_error(error)
      { error: error.message, provider: provider_name }
    end
  end
end
