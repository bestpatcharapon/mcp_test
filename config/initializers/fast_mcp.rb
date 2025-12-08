# frozen_string_literal: true

# Load LLM client classes
require_relative '../../lib/llm_clients/base_client'
require_relative '../../lib/llm_clients/claude_client'
require_relative '../../lib/llm_clients/chatgpt_client'
require_relative '../../lib/llm_clients/deepseek_client'
require_relative '../../lib/llm_clients/gemini_client'
require_relative '../../lib/llm_clients/groq_client'

# Check if FastMcp is available and configure it
if defined?(FastMcp)
  FastMcp.configure do |config|
    # Server name
    config.name = "MCP Data Bridge Server"
    config.version = "1.0.0"

    # Register MCP Tools (deferred until classes are loaded)
    Rails.application.config.after_initialize do
      config.register_tool(DatabaseQueryTool) if defined?(DatabaseQueryTool)
      config.register_tool(AzureDataTool) if defined?(AzureDataTool)
      config.register_tool(AzureDevopsTool) if defined?(AzureDevopsTool)
      config.register_tool(ExternalApiTool) if defined?(ExternalApiTool)

      # Register MCP Resources
      config.register_resource(EmployeeResource) if defined?(EmployeeResource)
    end

    # Enable logging
    config.logger = Rails.logger
  end

  # Mount MCP server to Rails with Rack middleware
  Rails.application.config.after_initialize do
    if defined?(FastMcp::RackMiddleware)
      Rails.application.config.middleware.use FastMcp::RackMiddleware,
        path_prefix: '/mcp',
        server: FastMcp.server
      Rails.logger.info "✅ FastMcp server configured and mounted at /mcp"
    end
  end
else
  Rails.logger.warn "⚠️ FastMcp not loaded, MCP features disabled"
end
