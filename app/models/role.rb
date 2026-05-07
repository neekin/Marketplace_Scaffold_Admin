# frozen_string_literal: true

class Role < ApplicationRecord
  belongs_to :tenant, inverse_of: :roles
  has_many :role_permissions, dependent: :destroy, inverse_of: :role
  has_many :permissions, through: :role_permissions
  has_many :data_permission_rules, dependent: :destroy, inverse_of: :role

  validates :name, presence: true, length: { maximum: 80 }
  validates :key, presence: true, uniqueness: { scope: :tenant_id }, length: { maximum: 120 }

  before_validation :normalize_key

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(system: :desc, active: :desc, name: :asc) }

  private

  def normalize_key
    self.key = key.to_s.strip.presence || name.to_s.strip
  end
end
