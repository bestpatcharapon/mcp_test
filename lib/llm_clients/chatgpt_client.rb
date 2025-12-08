# frozen_string_literal: true

module LlmClients
  # OpenAI ChatGPT API client
  class ChatgptClient < BaseClient
    MODEL = "gpt-4o"

    def provider_name
      "chatgpt"
    end

    def chat(messages, model: MODEL, max_tokens: 4096, **options)
      return { error: "OpenAI API key not configured" } unless available?

      response = connection.post('/v1/chat/completions') do |req|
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
      ENV['OPENAI_API_KEY']
    end

    def base_url
      "https://api.openai.com"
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
