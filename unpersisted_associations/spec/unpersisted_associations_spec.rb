# frozen_string_literal: true

class Company < ActiveRecord::Base
end

class Department < ActiveRecord::Base
  belongs_to :company
end

class Badge < ActiveRecord::Base
  belongs_to :employee
end

class Photo < ActiveRecord::Base
  belongs_to :imageable, polymorphic: true
end

class Employee < ActiveRecord::Base
  extend UnpersistedAssociations

  belongs_to :department
  has_one :company, through: :department
  has_one :employer, through: :department, source: :company
  has_one :badge
  has_one :photo, as: :imageable
end

class PlainEmployee < ActiveRecord::Base
  self.table_name = "employees"

  belongs_to :department
  has_one :company, through: :department
end

RSpec.describe UnpersistedAssociations do
  let(:company) { Company.new }

  describe "a has_one through: reader" do
    it "walks an unsaved through record to its target" do
      employee = Employee.new(department: Department.new(company:))

      expect(employee.company).to be(company)
    end

    it "follows the source: option" do
      employee = Employee.new(department: Department.new(company:))

      expect(employee.employer).to be(company)
    end

    it "returns nil when the through record is missing" do
      expect(Employee.new.company).to be_nil
    end
  end

  describe "a has_one reader without through:" do
    it "reads the instance variable named after the association" do
      employee = Employee.new
      badge = Badge.new
      employee.instance_variable_set(:@badge, badge)

      expect(employee.badge).to be(badge)
    end

    it "reads the instance variable named by as:" do
      employee = Employee.new
      photo = Photo.new
      employee.instance_variable_set(:@imageable, photo)

      expect(employee.photo).to be(photo)
    end
  end

  it "returns what Rails loads when it finds a record" do
    employee = Employee.create!(department: Department.create!(company: Company.create!))
    badge = Badge.create!(employee:)

    expect(Employee.find(employee.id).badge).to eq(badge)
  end

  it "prepends a module named after each association" do
    expect(Employee.ancestors).to include(Employee::UnpersistedHasOneCompany)
  end

  it "leaves models that do not extend it to Rails" do
    employee = PlainEmployee.new(department: Department.new(company:))

    expect(employee.company).to be_nil
  end
end
