# frozen_string_literal: true

# MCP Resource for Employee data
class EmployeeResource < ApplicationResource
  uri "mcp://employees"
  resource_name "employees"
  description "Access employee directory data"
  mime_type "application/json"

  def content
    employees = Employee.all.limit(100)
    {
      total: Employee.count,
      employees: employees.as_json
    }.to_json
  end
end
