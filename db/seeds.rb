# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

default_tenant = Tenant.find_or_initialize_by(slug: "platform_default")
default_tenant.assign_attributes(
  name: "平台默认租户",
  active: true,
  default: true
)
default_tenant.save!

demo_users = [
  {
    username: "admin",
    name: "林产品",
    role: "增长负责人",
    initials: "LP",
    password: "Admin@123456"
  },
  {
    username: "ops",
    name: "周薇",
    role: "运营主管",
    initials: "ZW",
    password: "Ops@123456"
  }
]

demo_users.each do |attributes|
  user = User.find_or_initialize_by(username: attributes.fetch(:username))
  user.assign_attributes(attributes.merge(tenant: default_tenant))
  user.password = attributes.fetch(:password)
  user.password_confirmation = attributes.fetch(:password)
  user.save!
end
