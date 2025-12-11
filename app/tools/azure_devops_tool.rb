# frozen_string_literal: true

require 'net/http'
require 'json'
require 'base64'
require 'erb'

# MCP Tool for Azure DevOps operations
# Provides access to projects, sprints, work items, pipelines, repos, and pull requests
class AzureDevopsTool < ApplicationTool
  description "Fetch data from Azure DevOps (projects, sprints, work items, pipelines, repos, pull requests)"

  arguments do
    required(:operation).filled(:string).description(
      "Operation: list_projects, get_project, list_teams, list_team_members, " \
      "list_sprints, get_current_sprint, list_work_items, get_work_item, " \
      "list_pipelines, get_pipeline_runs, list_repositories, list_pull_requests"
    )
    optional(:project).filled(:string).description("Project name (uses default if not specified)")
    optional(:team).filled(:string).description("Team name")
    optional(:work_item_id).filled(:integer).description("Work item ID")
    optional(:work_item_type).filled(:string).description("Filter by type: User Story, Task, Bug, Feature")
    optional(:sprint_name).filled(:string).description("Sprint/iteration name")
    optional(:pipeline_id).filled(:integer).description("Pipeline ID")
    optional(:repo_name).filled(:string).description("Repository name")
    optional(:pr_status).filled(:string).description("PR status: active, completed, abandoned, all")
  end

  def call(operation:, **options)
    unless azure_devops_configured?
      return {
        status: "mock",
        message: "Azure DevOps not configured. Set AZURE_DEVOPS_ORG and AZURE_DEVOPS_PAT in .env",
        data: mock_data(operation, options)
      }
    end

    execute_operation(operation, options)
  rescue StandardError => e
    { error: e.message, backtrace: e.backtrace.first(3) }
  end

  private

  # ============================================
  # Configuration
  # ============================================

  def azure_devops_configured?
    ENV['AZURE_DEVOPS_ORG'].present? && ENV['AZURE_DEVOPS_PAT'].present?
  end

  def org
    ENV['AZURE_DEVOPS_ORG']
  end

  def pat
    ENV['AZURE_DEVOPS_PAT']
  end

  def default_project
    ENV['AZURE_DEVOPS_DEFAULT_PROJECT']
  end

  def base_url
    "https://dev.azure.com/#{org}"
  end

  def auth_header
    token = Base64.strict_encode64(":#{pat}")
    { "Authorization" => "Basic #{token}", "Content-Type" => "application/json" }
  end

  # Use ERB::Util.url_encode for proper %20 encoding (Azure DevOps doesn't accept + for spaces)
  def encode_path(str)
    ERB::Util.url_encode(str.to_s)
  end

  # ============================================
  # API Request Helper
  # ============================================

  def api_request(path, api_version: "7.1")
    separator = path.include?('?') ? '&' : '?'
    url = URI("#{path}#{separator}api-version=#{api_version}")
    
    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true
    http.read_timeout = 30
    
    request = Net::HTTP::Get.new(url, auth_header)
    response = http.request(request)
    
    if response.code.to_i >= 200 && response.code.to_i < 300
      JSON.parse(response.body)
    else
      { error: "API Error #{response.code}", message: response.body }
    end
  end

  # ============================================
  # Operation Router
  # ============================================

  def execute_operation(operation, options)
    case operation.to_s.downcase
    when 'list_projects'
      list_projects
    when 'get_project'
      get_project(options[:project] || default_project)
    when 'list_teams'
      list_teams(options[:project] || default_project)
    when 'list_team_members'
      list_team_members(options[:project] || default_project, options[:team])
    when 'list_sprints'
      list_sprints(options[:project] || default_project, options[:team])
    when 'get_current_sprint'
      get_current_sprint(options[:project] || default_project, options[:team])
    when 'list_work_items'
      list_work_items(options[:project] || default_project, options)
    when 'get_work_item'
      get_work_item(options[:work_item_id])
    when 'list_pipelines'
      list_pipelines(options[:project] || default_project)
    when 'get_pipeline_runs'
      get_pipeline_runs(options[:project] || default_project, options[:pipeline_id])
    when 'list_repositories'
      list_repositories(options[:project] || default_project)
    when 'list_pull_requests'
      list_pull_requests(options[:project] || default_project, options)
    else
      { error: "Unknown operation: #{operation}" }
    end
  end

  # ============================================
  # Projects & Teams
  # ============================================

  def list_projects
    data = api_request("#{base_url}/_apis/projects")
    return data if data[:error]
    
    {
      count: data['count'],
      projects: data['value']&.map do |p|
        {
          id: p['id'],
          name: p['name'],
          description: p['description'],
          state: p['state'],
          url: p['url']
        }
      end
    }
  end

  def get_project(project_name)
    return { error: "Project name required" } unless project_name
    api_request("#{base_url}/_apis/projects/#{encode_path(project_name)}")
  end

  def list_teams(project_name)
    return { error: "Project name required" } unless project_name
    
    # Try fetching teams
    data = api_request("#{base_url}/_apis/projects/#{encode_path(project_name)}/teams")
    
    # If project not found or error, return empty list instead of hard error to allow LLM to retry
    if data[:error]
      return { 
        count: 0, 
        teams: [], 
        message: "Could not fetch teams for project '#{project_name}'. Error: #{data[:message]}" 
      }
    end
    
    {
      count: data['count'],
      teams: data['value']&.map { |t| { id: t['id'], name: t['name'], description: t['description'] } }
    }
  end

  def list_team_members(project_name, team_name)
    return { error: "Project and team name required" } unless project_name && team_name
    
    data = api_request(
      "#{base_url}/_apis/projects/#{encode_path(project_name)}/teams/#{encode_path(team_name)}/members"
    )
    return data if data[:error]
    
    {
      count: data['count'],
      members: data['value']&.map do |m|
        identity = m['identity'] || {}
        {
          id: identity['id'],
          display_name: identity['displayName'],
          unique_name: identity['uniqueName'],
          is_team_admin: m['isTeamAdmin']
        }
      end
    }
  end

  # ============================================
  # Sprints / Iterations
  # ============================================

  def list_sprints(project_name, team_name = nil)
    return { error: "Project name required" } unless project_name
    
    team = team_name || "#{project_name} Team"
    data = api_request(
      "#{base_url}/#{encode_path(project_name)}/#{encode_path(team)}/_apis/work/teamsettings/iterations"
    )
    return data if data[:error]
    
    {
      count: data['count'],
      sprints: data['value']&.map do |s|
        attrs = s['attributes'] || {}
        {
          id: s['id'],
          name: s['name'],
          path: s['path'],
          start_date: attrs['startDate'],
          finish_date: attrs['finishDate'],
          time_frame: attrs['timeFrame']
        }
      end
    }
  end

  def get_current_sprint(project_name, team_name = nil)
    return { error: "Project name required" } unless project_name
    
    sprints = list_sprints(project_name, team_name)
    return sprints if sprints[:error]
    
    current = sprints[:sprints]&.find { |s| s[:time_frame] == 'current' }
    
    if current
      # Get work items in current sprint
      work_items = list_work_items(project_name, sprint_name: current[:path])
      
      {
        sprint: current,
        work_items_summary: summarize_work_items(work_items)
      }
    else
      { message: "No current sprint found", sprints: sprints[:sprints] }
    end
  end

  # ============================================
  # Work Items
  # ============================================

  def list_work_items(project_name, options = {})
    return { error: "Project name required" } unless project_name
    
    # Build WIQL query
    conditions = ["[System.TeamProject] = '#{project_name}'"]
    conditions << "[System.WorkItemType] = '#{options[:work_item_type]}'" if options[:work_item_type]
    conditions << "[System.IterationPath] UNDER '#{options[:sprint_name]}'" if options[:sprint_name]
    conditions << "[System.State] <> 'Removed'"
    
    # Add assigned_to filter - search by display name contains
    if options[:assigned_to].present?
      conditions << "[System.AssignedTo] CONTAINS '#{options[:assigned_to]}'"
    end
    
    wiql = {
      query: "SELECT [System.Id], [System.Title], [System.State], [System.AssignedTo], [System.WorkItemType] " \
             "FROM WorkItems WHERE #{conditions.join(' AND ')} ORDER BY [System.ChangedDate] DESC"
    }
    
    # Execute WIQL query
    url = URI("#{base_url}/#{encode_path(project_name)}/_apis/wit/wiql?api-version=7.1")
    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true
    
    request = Net::HTTP::Post.new(url, auth_header)
    request.body = wiql.to_json
    response = http.request(request)
    
    return { error: "WIQL Error", message: response.body } unless response.code.to_i == 200
    
    result = JSON.parse(response.body)
    work_item_ids = result['workItems']&.map { |wi| wi['id'] }&.first(50) # Limit to 50
    
    return { count: 0, work_items: [] } if work_item_ids.empty?
    
    # Fetch work item details
    fetch_work_item_details(work_item_ids)
  end

  def get_work_item(work_item_id)
    return { error: "Work item ID required" } unless work_item_id
    
    data = api_request("#{base_url}/_apis/wit/workitems/#{work_item_id}?$expand=all")
    return data if data[:error]
    
    format_work_item(data)
  end

  def fetch_work_item_details(ids)
    ids_param = ids.join(',')
    data = api_request(
      "#{base_url}/_apis/wit/workitems?ids=#{ids_param}&$expand=all"
    )
    return data if data[:error]
    
    {
      count: data['count'],
      work_items: data['value']&.map { |wi| format_work_item(wi) }
    }
  end

  def format_work_item(wi)
    fields = wi['fields'] || {}
    assigned_to = fields['System.AssignedTo'] || {}
    
    {
      id: wi['id'],
      title: fields['System.Title'],
      type: fields['System.WorkItemType'],
      state: fields['System.State'],
      assigned_to: assigned_to['displayName'],
      assigned_to_email: assigned_to['uniqueName'],
      priority: fields['Microsoft.VSTS.Common.Priority'],
      story_points: fields['Microsoft.VSTS.Scheduling.StoryPoints'],
      iteration_path: fields['System.IterationPath'],
      area_path: fields['System.AreaPath'],
      created_date: fields['System.CreatedDate'],
      changed_date: fields['System.ChangedDate'],
      description: fields['System.Description']&.gsub(/<[^>]*>/, '')&.slice(0, 200)
    }
  end

  def summarize_work_items(work_items_data)
    return {} unless work_items_data[:work_items]
    
    by_assignee = work_items_data[:work_items].group_by { |wi| wi[:assigned_to] || 'Unassigned' }
    by_type = work_items_data[:work_items].group_by { |wi| wi[:type] }
    by_state = work_items_data[:work_items].group_by { |wi| wi[:state] }
    
    {
      total: work_items_data[:count],
      by_assignee: by_assignee.transform_values(&:count),
      by_type: by_type.transform_values(&:count),
      by_state: by_state.transform_values(&:count),
      team_members: by_assignee.keys.reject { |k| k == 'Unassigned' }
    }
  end

  # ============================================
  # Pipelines
  # ============================================

  def list_pipelines(project_name)
    return { error: "Project name required" } unless project_name
    
    data = api_request("#{base_url}/#{encode_path(project_name)}/_apis/pipelines")
    return data if data[:error]
    
    {
      count: data['count'],
      pipelines: data['value']&.map do |p|
        {
          id: p['id'],
          name: p['name'],
          folder: p['folder'],
          revision: p['revision']
        }
      end
    }
  end

  def get_pipeline_runs(project_name, pipeline_id = nil)
    return { error: "Project name required" } unless project_name
    
    path = if pipeline_id
      "#{base_url}/#{encode_path(project_name)}/_apis/pipelines/#{pipeline_id}/runs"
    else
      "#{base_url}/#{encode_path(project_name)}/_apis/build/builds?$top=20"
    end
    
    data = api_request(path)
    return data if data[:error]
    
    runs = data['value'] || []
    {
      count: runs.size,
      runs: runs.map do |r|
        {
          id: r['id'],
          name: r['name'] || r['definition']&.dig('name'),
          state: r['state'] || r['status'],
          result: r['result'],
          created_date: r['createdDate'] || r['queueTime'],
          finished_date: r['finishedDate'],
          source_branch: r['sourceBranch'],
          requested_by: r['requestedBy']&.dig('displayName')
        }
      end
    }
  end

  # ============================================
  # Repositories
  # ============================================

  def list_repositories(project_name)
    return { error: "Project name required" } unless project_name
    
    data = api_request("#{base_url}/#{encode_path(project_name)}/_apis/git/repositories")
    return data if data[:error]
    
    {
      count: data['count'],
      repositories: data['value']&.map do |r|
        {
          id: r['id'],
          name: r['name'],
          default_branch: r['defaultBranch'],
          size: r['size'],
          web_url: r['webUrl']
        }
      end
    }
  end

  # ============================================
  # Pull Requests
  # ============================================

  def list_pull_requests(project_name, options = {})
    return { error: "Project name required" } unless project_name
    
    status = options[:pr_status] || 'active'
    repo_filter = options[:repo_name] ? "/#{encode_path(options[:repo_name])}" : ""
    
    path = "#{base_url}/#{encode_path(project_name)}/_apis/git/repositories#{repo_filter}/pullrequests?searchCriteria.status=#{status}"
    
    data = api_request(path)
    return data if data[:error]
    
    {
      count: data['count'],
      pull_requests: data['value']&.map do |pr|
        {
          id: pr['pullRequestId'],
          title: pr['title'],
          status: pr['status'],
          created_by: pr['createdBy']&.dig('displayName'),
          created_date: pr['creationDate'],
          source_branch: pr['sourceRefName']&.sub('refs/heads/', ''),
          target_branch: pr['targetRefName']&.sub('refs/heads/', ''),
          repository: pr['repository']&.dig('name'),
          reviewers: pr['reviewers']&.map { |r| { name: r['displayName'], vote: r['vote'] } }
        }
      end
    }
  end

  # ============================================
  # Mock Data
  # ============================================

  def mock_data(operation, _options)
    case operation.to_s.downcase
    when 'list_projects'
      { projects: [{ name: "Demo Project", state: "wellFormed" }] }
    when 'list_sprints', 'get_current_sprint'
      { sprints: [{ name: "Sprint 1", time_frame: "current", start_date: Date.today.to_s }] }
    when 'list_work_items'
      {
        work_items: [
          { id: 1, title: "Sample Task", type: "Task", state: "Active", assigned_to: "John Doe" },
          { id: 2, title: "Sample Bug", type: "Bug", state: "New", assigned_to: "Jane Smith" }
        ]
      }
    when 'list_pipelines'
      { pipelines: [{ id: 1, name: "CI Pipeline" }] }
    when 'list_pull_requests'
      { pull_requests: [{ id: 1, title: "Feature branch", status: "active", created_by: "Developer" }] }
    else
      { message: "Mock data for #{operation}" }
    end
  end
end
