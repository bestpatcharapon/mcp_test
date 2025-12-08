# frozen_string_literal: true

# Base class for all MCP Tools (standalone version)
class ApplicationTool
  class << self
    attr_accessor :tool_description, :tool_arguments

    def description(desc = nil)
      @tool_description = desc if desc
      @tool_description
    end

    def arguments(&block)
      @tool_arguments = block if block_given?
      @tool_arguments
    end

    def tool_name
      name.underscore.sub(/_tool$/, '')
    end
  end

  def call(**args)
    raise NotImplementedError, "Subclasses must implement #call"
  end
end
