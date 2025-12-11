# frozen_string_literal: true

# MCP Tool for querying database tables
class DatabaseQueryTool < ApplicationTool
  description "Query database for employees, offices, or documents data"

  arguments do
    required(:table).filled(:string).description("Table to query: employees, banana_offices, documents")
    optional(:filters).hash do
      optional(:id).filled(:integer)
      optional(:name).filled(:string)
      optional(:email).filled(:string)
      optional(:department).filled(:string)
      optional(:category).filled(:string)
      optional(:limit).filled(:integer)
    end
  end

  def call(table:, filters: {})
    model_class = find_model(table)
    return { error: "Unknown table: #{table}" } unless model_class

    results = apply_filters(model_class, filters)
    {
      table: table,
      count: results.count,
      data: results.as_json
    }
  rescue StandardError => e
    { error: e.message }
  end

  private

  def find_model(table)
    case table.to_s.downcase
    when 'employees', 'employee'
      Employee
    when 'banana_offices', 'banana_office', 'bananaoffice'
      BananaOffice
    when 'documents', 'document'
      Document
    end
  end

  def apply_filters(model, filters)
    query = model.all
    filters = filters.symbolize_keys if filters.respond_to?(:symbolize_keys)

    query = query.where(id: filters[:id]) if filters[:id]
    query = query.where("name LIKE ?", "%#{filters[:name]}%") if filters[:name]
    query = query.where("email LIKE ?", "%#{filters[:email]}%") if filters[:email]
    query = query.where(department: filters[:department]) if filters[:department]
    query = query.where(category: filters[:category]) if filters[:category]
    
    # HR-specific filters
    query = query.where(position: filters[:position]) if filters[:position]
    query = query.where("salary >= ?", filters[:salary_min]) if filters[:salary_min]
    query = query.where("salary <= ?", filters[:salary_max]) if filters[:salary_max]
    query = query.where(performance_score: filters[:performance_score]) if filters[:performance_score]
    query = query.where(employment_status: filters[:employment_status]) if filters[:employment_status]
    query = query.where("age >= ?", filters[:age_min]) if filters[:age_min]
    query = query.where("age <= ?", filters[:age_max]) if filters[:age_max]
    query = query.where(gender: filters[:gender]) if filters[:gender]
    
    query = query.limit(filters[:limit] || 100)

    query
  end
end
