# frozen_string_literal: true

# Base class for all MCP Resources
class ApplicationResource < FastMcp::Resource
  def self.resource_name
    name.underscore.sub(/_resource$/, '')
  end
end
