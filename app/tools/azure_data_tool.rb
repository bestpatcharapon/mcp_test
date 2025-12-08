# frozen_string_literal: true

# MCP Tool for Azure data operations (mock implementation)
class AzureDataTool < ApplicationTool
  description "Fetch data from Azure services (storage, databases, etc.)"

  arguments do
    required(:service).filled(:string).description("Azure service: blob, sql, cosmos")
    required(:operation).filled(:string).description("Operation: list, get, query")
    optional(:resource_name).filled(:string)
    optional(:query).filled(:string)
  end

  def call(service:, operation:, resource_name: nil, query: nil)
    # Check Azure configuration
    unless azure_configured?
      return {
        status: "mock",
        message: "Azure not configured. Returning mock data.",
        data: mock_azure_data(service, operation)
      }
    end

    # Real Azure implementation would go here
    fetch_azure_data(service, operation, resource_name, query)
  rescue StandardError => e
    { error: e.message }
  end

  private

  def azure_configured?
    ENV['AZURE_TENANT_ID'].present? &&
      ENV['AZURE_CLIENT_ID'].present? &&
      ENV['AZURE_CLIENT_SECRET'].present?
  end

  def mock_azure_data(service, operation)
    case service.to_s.downcase
    when 'blob'
      {
        containers: [
          { name: "documents", last_modified: Time.current.iso8601 },
          { name: "backups", last_modified: 1.day.ago.iso8601 }
        ]
      }
    when 'sql'
      {
        databases: [
          { name: "production_db", status: "online" },
          { name: "analytics_db", status: "online" }
        ]
      }
    when 'cosmos'
      {
        containers: [
          { name: "users", partition_key: "/userId" },
          { name: "orders", partition_key: "/orderId" }
        ]
      }
    else
      { message: "Unknown service: #{service}" }
    end
  end

  def fetch_azure_data(service, operation, resource_name, query)
    # TODO: Implement real Azure SDK integration
    mock_azure_data(service, operation)
  end
end
