class AddHrFieldsToEmployees < ActiveRecord::Migration[8.1]
  def change
    add_column :employees, :salary, :integer
    add_column :employees, :hire_date, :date
    add_column :employees, :performance_score, :string
    add_column :employees, :employment_status, :string
    add_column :employees, :employment_type, :string
    add_column :employees, :manager_id, :integer
    add_column :employees, :age, :integer
    add_column :employees, :gender, :string
    add_column :employees, :satisfaction_score, :float
    add_column :employees, :days_late, :integer
    add_column :employees, :projects_completed, :integer
  end
end
