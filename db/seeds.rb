# frozen_string_literal: true

# Seed data for development and testing

puts "🌱 Seeding database..."

# Create employees
employees_data = [
  { name: "Somchai Jaidee", email: "somchai@bananaoffice.com", department: "Engineering", position: "Senior Developer" },
  { name: "Pranee Suksawat", email: "pranee@bananaoffice.com", department: "Engineering", position: "Tech Lead" },
  { name: "Wichai Thongdee", email: "wichai@bananaoffice.com", department: "Marketing", position: "Marketing Manager" },
  { name: "Siriporn Kaewkla", email: "siriporn@bananaoffice.com", department: "HR", position: "HR Director" },
  { name: "Nattapong Sriwan", email: "nattapong@bananaoffice.com", department: "Finance", position: "Financial Analyst" },
  { name: "Kulthida Rattana", email: "kulthida@bananaoffice.com", department: "Engineering", position: "DevOps Engineer" },
  { name: "Piyawat Chonlawit", email: "piyawat@bananaoffice.com", department: "Sales", position: "Sales Representative" },
  { name: "Araya Pongpat", email: "araya@bananaoffice.com", department: "Engineering", position: "Junior Developer" }
]

employees_data.each do |data|
  Employee.find_or_create_by!(email: data[:email]) do |emp|
    emp.name = data[:name]
    emp.department = data[:department]
    emp.position = data[:position]
  end
end

# Load HR Dataset from JSON (311 employees with full HR data)
require 'json'
hr_file = Rails.root.join('hr_dataset.json')
if File.exist?(hr_file)
  puts "📂 Found hr_dataset.json, seeding 311 employees with full HR data..."
  hr_employees = JSON.parse(File.read(hr_file))
  
  hr_employees.each do |emp|
    Employee.find_or_create_by!(email: emp['email']) do |e|
      e.name = "#{emp['first_name']} #{emp['last_name']}"
      e.department = emp['department']
      e.position = emp['position']
      e.salary = emp['salary']
      e.hire_date = emp['hire_date']
      e.performance_score = emp['performance_score']
      e.employment_status = emp['employment_status']
      e.employment_type = emp['employment_type']
      e.manager_id = emp['manager_id']
      e.age = emp['age']
      e.gender = emp['gender']
      e.satisfaction_score = emp['satisfaction_score']
      e.days_late = emp['days_late_last_30']
      e.projects_completed = emp['projects_completed']
    end
  end
  puts "✅ Created #{hr_employees.length} employees from HR dataset"
else
  # Fallback to mock_users.json if hr_dataset.json doesn't exist
  mock_file = Rails.root.join('mock_users.json')
  if File.exist?(mock_file)
    puts "📂 Found mock_users.json, seeding dynamic data..."
    mock_users = JSON.parse(File.read(mock_file))
    
    mock_users.each do |user|
      Employee.find_or_create_by!(email: user['email']) do |emp|
        emp.name = user['first_name']
        emp.department = 'Engineering'
        emp.position = user['role']
      end
    end
    puts "✅ Created #{mock_users.length} mock employees from JSON"
  else
    puts "⚠️  No HR dataset found, using hardcoded employees only."
  end
end

puts "✅ Created #{Employee.count} employees total"

# Create banana offices
offices_data = [
  { name: "Bangkok HQ", location: "Bangkok, Thailand", contact: "+66-2-XXX-XXXX", description: "Main headquarters in Bangkok" },
  { name: "Chiang Mai Office", location: "Chiang Mai, Thailand", contact: "+66-53-XXX-XXX", description: "Northern region office" },
  { name: "Phuket Branch", location: "Phuket, Thailand", contact: "+66-76-XXX-XXX", description: "Southern holiday resort branch" }
]

offices_data.each do |data|
  BananaOffice.find_or_create_by!(name: data[:name]) do |office|
    office.location = data[:location]
    office.contact = data[:contact]
    office.description = data[:description]
  end
end
puts "✅ Created #{BananaOffice.count} banana offices"

# Create documents
documents_data = [
  { title: "Company Policy 2024", category: "policy", content: "This document outlines company policies...", metadata: { version: "1.0", author: "HR" } },
  { title: "Employee Handbook", category: "handbook", content: "Welcome to BananaOffice! This handbook...", metadata: { version: "2.3", author: "HR" } },
  { title: "Technical Guidelines", category: "technical", content: "Code standards and best practices...", metadata: { version: "1.5", author: "Engineering" } },
  { title: "Azure Integration Guide", category: "technical", content: "How to integrate with Azure services...", metadata: { version: "1.0", author: "DevOps" } }
]

documents_data.each do |data|
  Document.find_or_create_by!(title: data[:title]) do |doc|
    doc.category = data[:category]
    doc.content = data[:content]
    doc.metadata = data[:metadata]
  end
end
puts "✅ Created #{Document.count} documents"

puts "🎉 Seeding complete!"
