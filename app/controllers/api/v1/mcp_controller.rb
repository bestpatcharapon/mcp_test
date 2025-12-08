# frozen_string_literal: true

# API Controller for MCP status and info
class Api::V1::McpController < ApplicationController
  # GET /api/v1/mcp/status
  # Get MCP server status
  def status
    render json: {
      name: "MCP Data Bridge Server",
      version: "1.0.0",
      status: "running",
      tools: available_tools,
      resources: available_resources,
      llm_providers: LlmService.provider_status
    }
  end

  # POST /api/v1/mcp/tools/:tool_name
  # Execute MCP tool directly
  def execute_tool
    tool_name = params[:tool_name]
    tool_args = params[:args]&.to_unsafe_h || {}

    tool_class = find_tool(tool_name)
    unless tool_class
      return render json: { error: "Tool '#{tool_name}' not found" }, status: :not_found
    end

    result = tool_class.new.call(**tool_args.deep_symbolize_keys)
    render json: { tool: tool_name, result: result }
  rescue StandardError => e
    render json: { error: e.message }, status: :internal_server_error
  end

  private

  def available_tools
    [
      { name: 'database_query', description: 'Query database tables' },
      { name: 'azure_data', description: 'Fetch Azure data' },
      { name: 'external_api', description: 'Call external APIs' }
    ]
  end

  def available_resources
    [
      { name: 'employees', uri: 'mcp://employees', description: 'Employee directory' }
    ]
  end

  def find_tool(name)
    case name.to_s
    when 'database_query' then DatabaseQueryTool
    when 'azure_data' then AzureDataTool
    when 'external_api' then ExternalApiTool
    end
  end
end
