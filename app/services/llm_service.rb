# frozen_string_literal: true

# Main LLM Service - unified interface for multiple LLM providers
class LlmService
  PROVIDERS = {
    'claude' => 'LlmClients::ClaudeClient',
    'chatgpt' => 'LlmClients::ChatgptClient',
    'deepseek' => 'LlmClients::DeepseekClient',
    'gemini' => 'LlmClients::GeminiClient',
    'groq' => 'LlmClients::GroqClient'
  }.freeze

  attr_reader :provider, :client

  def initialize(provider: 'claude')
    @provider = provider.to_s.downcase
    @client = build_client
  end

  # Send a chat message to the selected LLM
  def chat(messages, **options)
    unless client
      return { error: "Provider '#{provider}' not found or not configured" }
    end

    client.chat(messages, **options)
  end

  # Check if the current provider is available
  def available?
    client&.available?
  end

  # List all available providers
  def self.available_providers
    PROVIDERS.keys.select do |name|
      new(provider: name).available?
    end
  end

  # List all providers with their status
  def self.provider_status
    PROVIDERS.keys.map do |name|
      service = new(provider: name)
      { name: name, available: service.available? }
    end
  end

  # Try providers in order until one works
  def self.chat_with_fallback(messages, providers: nil, **options)
    providers ||= available_providers
    
    providers.each do |provider_name|
      service = new(provider: provider_name)
      next unless service.available?

      result = service.chat(messages, **options)
      return result unless result[:error]
    end

    { error: "All providers failed or unavailable" }
  end

  private

  def build_client
    client_class = PROVIDERS[@provider]
    return nil unless client_class

    client_class.constantize.new
  rescue NameError => e
    Rails.logger.error("Failed to load LLM client: #{e.message}")
    nil
  end
end
