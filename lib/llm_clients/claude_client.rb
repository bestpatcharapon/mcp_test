# frozen_string_literal: true

module LlmClients
  # Anthropic Claude API client
  class ClaudeClient < BaseClient
    MODEL = "claude-sonnet-4-20250514"

    def provider_name
      "claude"
    end

    def chat(messages, model: MODEL, max_tokens: 4096, **options)
      return { error: "Claude API key not configured" } unless available?

      response = connection.post('/v1/messages') do |req|
        req.body = {
          model: model,
          max_tokens: max_tokens,
          messages: format_messages(messages),
          **options
        }
      end

      parse_response(response)
    rescue Faraday::Error => e
      format_error(e)
    end

    protected

    def default_api_key
      ENV['CLAUDE_API_KEY']
    end

    def base_url
      "https://api.anthropic.com"
    end

    def configure_auth(conn)
      conn.headers['x-api-key'] = api_key
      conn.headers['anthropic-version'] = '2023-06-01'
      conn.headers['Content-Type'] = 'application/json'
    end

    private

    def format_messages(messages)
      messages.map do |msg|
        {
          role: msg[:role] || msg['role'],
          content: msg[:content] || msg['content']
        }
      end
    end

    def parse_response(response)
      if response.success?
        body = response.body
        {
          provider: provider_name,
          content: body.dig('content', 0, 'text'),
          model: body['model'],
          usage: body['usage']
        }
      else
        { error: response.body, status: response.status }
      end
    end
  end
end
