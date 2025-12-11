#!/usr/bin/env python3
"""
Generate a realistic HR dataset with 311 employees
Similar to Kaggle Human Resources Dataset structure
"""

import json
import random
from faker import Faker

fake = Faker()

# Define realistic departments and positions
DEPARTMENTS = {
    "Engineering": ["Software Engineer", "Senior Engineer", "Tech Lead", "DevOps Engineer", "QA Engineer", "Data Engineer", "Frontend Developer", "Backend Developer", "Full Stack Developer", "Engineering Manager"],
    "Sales": ["Sales Representative", "Account Executive", "Sales Manager", "Business Development", "Sales Director", "Regional Manager"],
    "Marketing": ["Marketing Coordinator", "Content Creator", "Digital Marketing Specialist", "Marketing Manager", "Brand Manager", "SEO Specialist"],
    "HR": ["HR Coordinator", "HR Manager", "Recruiter", "Talent Acquisition", "HR Director", "People Operations"],
    "Finance": ["Financial Analyst", "Accountant", "Finance Manager", "Controller", "CFO", "Payroll Specialist"],
    "Operations": ["Operations Coordinator", "Operations Manager", "Project Manager", "Business Analyst", "Operations Director"],
    "Customer Service": ["Support Specialist", "Customer Success Manager", "Support Lead", "Customer Experience Manager"],
    "IT": ["IT Support", "System Administrator", "Network Engineer", "IT Manager", "Security Analyst"],
    "Legal": ["Legal Counsel", "Paralegal", "Contract Manager", "Compliance Officer"],
    "Executive": ["CEO", "COO", "CTO", "VP of Engineering", "VP of Sales", "VP of Marketing"]
}

PERFORMANCE_RATINGS = ["Exceeds Expectations", "Meets Expectations", "Needs Improvement", "PIP"]
EMPLOYMENT_STATUS = ["Active", "On Leave", "Terminated", "Resigned"]
EMPLOYMENT_TYPE = ["Full-Time", "Part-Time", "Contract", "Intern"]

def generate_employee(emp_id: int) -> dict:
    """Generate a single employee record"""
    department = random.choice(list(DEPARTMENTS.keys()))
    position = random.choice(DEPARTMENTS[department])
    
    # Salary ranges based on position level
    base_salary = 30000
    if "Manager" in position or "Director" in position or "Lead" in position:
        base_salary = random.randint(80000, 150000)
    elif "Senior" in position or "VP" in position or "C" == position[0]:
        base_salary = random.randint(100000, 200000)
    else:
        base_salary = random.randint(35000, 85000)
    
    # Generate realistic hire date (within last 10 years)
    hire_date = fake.date_between(start_date='-10y', end_date='today')
    
    # Performance weighted towards "Meets Expectations"
    performance = random.choices(
        PERFORMANCE_RATINGS,
        weights=[15, 70, 10, 5]
    )[0]
    
    # Most employees are active
    status = random.choices(
        EMPLOYMENT_STATUS,
        weights=[85, 5, 5, 5]
    )[0]
    
    return {
        "employee_id": emp_id,
        "first_name": fake.first_name(),
        "last_name": fake.last_name(),
        "email": f"{fake.user_name()}@company.com",
        "department": department,
        "position": position,
        "salary": base_salary,
        "hire_date": hire_date.isoformat(),
        "performance_score": performance,
        "employment_status": status,
        "employment_type": random.choices(EMPLOYMENT_TYPE, weights=[80, 10, 8, 2])[0],
        "manager_id": random.randint(1, 20) if emp_id > 20 else None,  # First 20 are managers
        "age": random.randint(22, 65),
        "gender": random.choice(["Male", "Female", "Non-Binary"]),
        "satisfaction_score": round(random.uniform(1, 5), 1),
        "days_late_last_30": random.choices([0, 1, 2, 3, 4, 5], weights=[60, 20, 10, 5, 3, 2])[0],
        "projects_completed": random.randint(0, 25)
    }

def main():
    print("🏢 Generating 311 employee records...")
    
    employees = [generate_employee(i + 1) for i in range(311)]
    
    # Save as JSON
    output_file = "hr_dataset.json"
    with open(output_file, 'w', encoding='utf-8') as f:
        json.dump(employees, f, indent=2, ensure_ascii=False)
    
    print(f"✅ Generated {len(employees)} employees")
    print(f"📄 Saved to {output_file}")
    
    # Print sample
    print("\n📊 Sample employee:")
    print(json.dumps(employees[0], indent=2))
    
    # Print department distribution
    dept_counts = {}
    for emp in employees:
        dept = emp['department']
        dept_counts[dept] = dept_counts.get(dept, 0) + 1
    
    print("\n📈 Department Distribution:")
    for dept, count in sorted(dept_counts.items(), key=lambda x: -x[1]):
        print(f"  {dept}: {count}")

if __name__ == "__main__":
    main()
