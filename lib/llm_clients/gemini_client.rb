# frozen_string_literal: true

module LlmClients
  # Google Gemini API client with tool calling support
  class GeminiClient < BaseClient
    MODEL = "gemini-2.5-flash"

    def provider_name
      "gemini"
    end

    def chat(messages, model: MODEL, max_tokens: 8192, tools: nil, **options)
      return { error: "Gemini API key not configured" } unless available?

      body = {
        contents: format_messages(messages),
        generationConfig: {
          maxOutputTokens: max_tokens
        }
      }
      
      # Add tools if provided (convert from OpenAI to Gemini format)
      if tools.present?
        body[:tools] = [{ functionDeclarations: convert_tools(tools) }]
      end

      response = connection.post("/v1beta/models/#{model}:generateContent?key=#{api_key}") do |req|
        req.body = body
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
      messages.filter_map do |msg|
        role = msg[:role] || msg['role']
        content = msg[:content] || msg['content']
        tool_calls = msg[:tool_calls] || msg['tool_calls']
        
        # Skip system messages - Gemini handles via systemInstruction
        next if role == 'system'
        
        # Handle assistant messages with function calls
        if role == 'assistant' && tool_calls.present?
          # Gemini expects model role with functionCall parts
          {
            role: 'model',
            parts: tool_calls.map do |tc|
              func = tc[:function] || tc['function'] || tc
              {
                functionCall: {
                  name: func[:name] || func['name'],
                  args: parse_args(func[:arguments] || func['arguments'])
                }
              }
            end
          }
        # Handle tool results (functionResponse)
        elsif role == 'tool'
          tool_name = msg[:name] || msg['name']
          tool_content = msg[:content] || msg['content']
          {
            role: 'user',
            parts: [{
              functionResponse: {
                name: tool_name,
                response: parse_tool_response(tool_content)
              }
            }]
          }
        # Regular assistant message
        elsif role == 'assistant'
          {
            role: 'model',
            parts: [{ text: content.to_s }]
          }
        # User message
        else
          {
            role: 'user',
            parts: [{ text: content.to_s }]
          }
        end
      end
    end

    def parse_args(args)
      return {} if args.nil?
      return args if args.is_a?(Hash)
      JSON.parse(args) rescue {}
    end

    def parse_tool_response(content)
      return { result: content } if content.is_a?(String)
      content
    end

    def convert_tools(openai_tools)
      openai_tools.map do |tool|
        func = tool[:function] || tool['function']
        {
          name: func[:name] || func['name'],
          description: func[:description] || func['description'],
          parameters: convert_parameters(func[:parameters] || func['parameters'])
        }
      end
    end

    def convert_parameters(params)
      return {} unless params
      
      # Gemini uses similar format to OpenAI
      {
        type: params[:type] || params['type'] || 'object',
        properties: params[:properties] || params['properties'] || {},
        required: params[:required] || params['required'] || []
      }
    end

    def parse_response(response)
      if response.success?
        body = response.body
        candidate = body.dig('candidates', 0) || {}
        content = candidate.dig('content') || {}
        parts = content['parts'] || []
        
        result = {
          provider: provider_name,
          content: extract_text(parts),
          model: body['modelVersion'],
          usage: body['usageMetadata']
        }
        
        # Check for function calls
        function_calls = extract_function_calls(parts)
        if function_calls.present?
          result[:tool_calls] = function_calls
        end
        
        result
      else
        { error: response.body, status: response.status }
      end
    end

    def extract_text(parts)
      parts.filter_map { |p| p['text'] }.join
    end

    def extract_function_calls(parts)
      parts.filter_map do |part|
        next unless part['functionCall']
        
        fc = part['functionCall']
        {
          id: "call_#{SecureRandom.hex(8)}",
          type: 'function',
          function: {
            name: fc['name'],
            arguments: fc['args'] || {}
          }
        }
      end
    end
  end
end

