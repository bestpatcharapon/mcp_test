# frozen_string_literal: true

# API Controller for LLM interactions
class Api::V1::LlmController < ApplicationController
  # POST /api/v1/llm/chat
  # Chat with selected LLM provider
  def chat
    provider = params[:provider] || 'groq'  # Groq works best
    messages = params[:messages] || []
    use_tools = params.fetch(:use_tools, true)  # Enable tools by default

    if messages.empty?
      return render json: { error: "Messages are required" }, status: :bad_request
    end

    service = LlmService.new(provider: provider)
    
    unless service.available?
      return render json: { error: "Provider '#{provider}' not available" }, status: :service_unavailable
    end

    # Use chat_with_tools if enabled, otherwise regular chat
    result = if use_tools
      service.chat_with_tools(messages, **chat_options)
    else
      service.chat(messages, **chat_options)
    end
    
    render json: result
  end

  # GET /api/v1/llm/providers
  # List all available providers
  def providers
    render json: {
      available: LlmService.available_providers,
      all: LlmService.provider_status
    }
  end

  # POST /api/v1/llm/chat_with_fallback
  # Chat with automatic fallback to next provider
  def chat_with_fallback
    messages = params[:messages] || []

    if messages.empty?
      return render json: { error: "Messages are required" }, status: :bad_request
    end

    result = LlmService.chat_with_fallback(messages, **chat_options)
    render json: result
  end

  private

  def chat_options
    options = {}
    options[:max_tokens] = params[:max_tokens].to_i if params[:max_tokens]
    options[:model] = params[:model] if params[:model]
    options
  end
end
