# frozen_string_literal: true

# MCP Tool for calling external APIs with authorization
class ExternalApiTool < ApplicationTool
  description "Call external APIs with proper authorization"

  arguments do
    required(:api_name).filled(:string).description("API to call: weather, currency, news")
    optional(:params).hash do
      optional(:query).filled(:string)
      optional(:location).filled(:string)
      optional(:from_currency).filled(:string)
      optional(:to_currency).filled(:string)
    end
  end

  def call(api_name:, params: {})
    # Authorization check
    unless authorized?
      return { error: "Unauthorized access. MCP_AUTH_TOKEN required." }
    end

    case api_name.to_s.downcase
    when 'weather'
      fetch_weather(params)
    when 'currency'
      fetch_currency(params)
    when 'news'
      fetch_news(params)
    else
      { error: "Unknown API: #{api_name}" }
    end
  rescue StandardError => e
    { error: e.message }
  end

  private

  def authorized?
    # In production, validate actual token
    ENV['MCP_AUTH_TOKEN'].present?
  end

  def fetch_weather(params)
    location = params[:location] || "Bangkok"
    # Mock weather data
    {
      api: "weather",
      location: location,
      data: {
        temperature: rand(25..35),
        humidity: rand(60..90),
        condition: %w[sunny cloudy rainy].sample,
        updated_at: Time.current.iso8601
      }
    }
  end

  def fetch_currency(params)
    from = params[:from_currency] || "USD"
    to = params[:to_currency] || "THB"
    # Mock currency data
    {
      api: "currency",
      from: from,
      to: to,
      rate: from == "USD" && to == "THB" ? 35.5 : 1.0,
      updated_at: Time.current.iso8601
    }
  end

  def fetch_news(params)
    query = params[:query] || "technology"
    # Mock news data
    {
      api: "news",
      query: query,
      articles: [
        { title: "AI Revolution Continues", source: "Tech Daily", date: Date.today.to_s },
        { title: "Cloud Computing Trends 2024", source: "Cloud Weekly", date: Date.today.to_s }
      ]
    }
  end
end
