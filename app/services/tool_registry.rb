# frozen_string_literal: true

# Registry for all available MCP Tools
# Provides tool discovery and execution for LLM integration
class ToolRegistry
  # List of all available tool classes
  TOOLS = [
    'AzureDevopsTool',
    'DatabaseQueryTool',
    'AzureDataTool',
    'ExternalApiTool'
  ].freeze

  class << self
    # Get all available tool instances
    def available_tools
      TOOLS.filter_map do |tool_class_name|
        tool_class_name.constantize
      rescue NameError
        nil
      end
    end

    # Convert tools to OpenAI/Groq function calling format
    def to_openai_format
      available_tools.map do |tool_class|
        {
          type: "function",
          function: build_function_definition(tool_class)
        }
      end
    end

    # Execute a tool by name with given arguments
    def execute(tool_name, arguments)
      tool_class = find_tool(tool_name)
      return { error: "Tool '#{tool_name}' not found" } unless tool_class

      tool_instance = tool_class.new
      tool_instance.call(**arguments.symbolize_keys)
    rescue StandardError => e
      { error: e.message, backtrace: e.backtrace.first(3) }
    end

    # Find a tool class by name
    def find_tool(name)
      normalized = name.to_s.underscore.sub(/_tool$/, '')
      available_tools.find do |tool|
        tool.tool_name == normalized || tool.name.underscore == name.to_s.underscore
      end
    end

    private

    def build_function_definition(tool_class)
      {
        name: tool_class.tool_name,
        description: tool_class.tool_description || "Execute #{tool_class.tool_name}",
        parameters: build_parameters(tool_class)
      }
    end

    def build_parameters(tool_class)
      # Get tool arguments from the class
      params = extract_tool_parameters(tool_class)
      
      {
        type: "object",
        properties: params[:properties],
        required: params[:required]
      }
    end

    def extract_tool_parameters(tool_class)
      properties = {}
      required = []

      # Parse tool arguments - this is a simplified version
      # In production, you'd want more robust argument parsing
      case tool_class.name
      when 'AzureDevopsTool'
        properties = {
          operation: {
            type: "string",
            description: "Operation: list_projects, get_project, list_teams, list_team_members, list_sprints, get_current_sprint, list_work_items, get_work_item, list_pipelines, get_pipeline_runs, list_repositories, list_pull_requests",
            enum: %w[list_projects get_project list_teams list_team_members list_sprints get_current_sprint list_work_items get_work_item list_pipelines get_pipeline_runs list_repositories list_pull_requests]
          },
          project: {
            type: "string",
            description: "Project name. Use 'Banana Test Engineer' or 'Banana Bootcamp'"
          },
          team: {
            type: "string",
            description: "Team name"
          },
          work_item_id: {
            type: "integer",
            description: "Work item ID"
          },
          work_item_type: {
            type: "string",
            description: "Filter by type: User Story, Task, Bug, Feature"
          },
          assigned_to: {
            type: "string",
            description: "Filter work items by assignee name (e.g., 'Aunyamanee', 'Patcharapon')"
          }
        }
        required = ["operation"]
      when 'DatabaseQueryTool'
        properties = {
          query_type: {
            type: "string",
            description: "Type of query to execute"
          },
          table_name: {
            type: "string",
            description: "Table name to query"
          }
        }
        required = ["query_type"]
      else
        # Default minimal parameters
        properties = {
          action: {
            type: "string",
            description: "Action to perform"
          }
        }
        required = ["action"]
      end

      { properties: properties, required: required }
    end
  end
end
