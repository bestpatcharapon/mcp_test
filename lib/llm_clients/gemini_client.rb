# frozen_string_literal: true

module LlmClients
  # Google Gemini API client
  class GeminiClient < BaseClient
    MODEL = "gemini-2.0-flash"

    def provider_name
      "gemini"
    end

    def chat(messages, model: MODEL, max_tokens: 4096, **options)
      return { error: "Gemini API key not configured" } unless available?

      response = connection.post("/v1beta/models/#{model}:generateContent?key=#{api_key}") do |req|
        req.body = {
          contents: format_messages(messages),
          generationConfig: {
            maxOutputTokens: max_tokens
          }
        }
      end

      parse_response(response)
    rescue Faraday::Error => e
      format_error(e)
    end

    protected

    def default_api_key
      ENV['GEMINI_API_KEY']
    end

    def base_url
      "https://generativelanguage.googleapis.com"
    end

    def configure_auth(conn)
      # Gemini uses API key in URL, not header
      conn.headers['Content-Type'] = 'application/json'
    end

    private

    def format_messages(messages)
      messages.map do |msg|
        role = msg[:role] || msg['role']
        # Gemini uses 'user' and 'model' instead of 'assistant'
        gemini_role = role == 'assistant' ? 'model' : role
        {
          role: gemini_role,
          parts: [{ text: msg[:content] || msg['content'] }]
        }
      end
    end

    def parse_response(response)
      if response.success?
        body = response.body
        {
          provider: provider_name,
          content: body.dig('candidates', 0, 'content', 'parts', 0, 'text'),
          model: body.dig('modelVersion'),
          usage: body['usageMetadata']
        }
      else
        { error: response.body, status: response.status }
      end
    end
  end
end
