# frozen_string_literal: true

module LlmClients
  # Groq API client (fast inference) with tool calling support
  class GroqClient < BaseClient
    MODEL = "llama-3.3-70b-versatile"

    def provider_name
      "groq"
    end

    def chat(messages, model: MODEL, max_tokens: 4096, tools: nil, **options)
      return { error: "Groq API key not configured" } unless available?

      body = {
        model: model,
        max_tokens: max_tokens,
        messages: format_messages(messages)
      }
      
      # Add tools if provided
      if tools.present?
        body[:tools] = tools
        body[:tool_choice] = "auto"  # Force proper tool calling format
      end

      response = connection.post('/openai/v1/chat/completions') do |req|
        req.body = body.merge(options.except(:tools))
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
        role = msg[:role] || msg['role']
        content = msg[:content] || msg['content']
        
        formatted = { role: role, content: content }
        
        # Handle assistant messages with tool calls
        if role == 'assistant' && (msg[:tool_calls] || msg['tool_calls'])
          tool_calls = msg[:tool_calls] || msg['tool_calls']
          formatted[:tool_calls] = tool_calls.map do |tc|
            {
              id: tc[:id] || tc['id'],
              type: tc[:type] || tc['type'] || 'function',
              function: {
                name: tc.dig(:function, :name) || tc.dig('function', 'name'),
                arguments: format_arguments(tc.dig(:function, :arguments) || tc.dig('function', 'arguments'))
              }
            }
          end
        end
        
        # Handle tool call results
        if role == 'tool'
          formatted[:tool_call_id] = msg[:tool_call_id] || msg['tool_call_id']
          formatted[:name] = msg[:name] || msg['name']
        end
        
        formatted
      end
    end

    def format_arguments(args)
      return args if args.is_a?(String)
      args.to_json
    end

    def parse_response(response)
      if response.success?
        body = response.body
        message = body.dig('choices', 0, 'message') || {}
        
        result = {
          provider: provider_name,
          content: message['content'],
          model: body['model'],
          usage: body['usage']
        }
        
        # Check for tool calls
        if message['tool_calls'].present?
          result[:tool_calls] = message['tool_calls'].map do |tc|
            {
              id: tc['id'],
              type: tc['type'],
              function: {
                name: tc.dig('function', 'name'),
                arguments: parse_arguments(tc.dig('function', 'arguments'))
              }
            }
          end
        end
        
        result
      else
        { error: response.body, status: response.status }
      end
    end

    def parse_arguments(args_string)
      return {} if args_string.blank?
      JSON.parse(args_string)
    rescue JSON::ParserError
      {}
    end
  end
end

