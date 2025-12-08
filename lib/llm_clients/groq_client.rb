# frozen_string_literal: true

module LlmClients
  # Groq API client (fast inference)
  class GroqClient < BaseClient
    MODEL = "llama-3.3-70b-versatile"

    def provider_name
      "groq"
    end

    def chat(messages, model: MODEL, max_tokens: 4096, **options)
      return { error: "Groq API key not configured" } unless available?

      response = connection.post('/openai/v1/chat/completions') do |req|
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
      ENV['GROQ_API_KEY']
    end

    def base_url
      "https://api.groq.com"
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
          content: body.dig('choices', 0, 'message', 'content'),
          model: body['model'],
          usage: body['usage']
        }
      else
        { error: response.body, status: response.status }
      end
    end
  end
end
