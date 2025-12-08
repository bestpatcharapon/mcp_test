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
puts "✅ Created #{Employee.count} employees"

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
