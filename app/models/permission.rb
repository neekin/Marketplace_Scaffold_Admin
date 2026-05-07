# frozen_string_literal: true

class Permission < ApplicationRecord
  belongs_to :tenant, inverse_of: :permissions
  has_many :role_permissions, dependent: :destroy, inverse_of: :permission
  has_many :roles, through: :role_permissions

  validates :name, presence: true, length: { maximum: 100 }
  validates :category, presence: true, length: { maximum: 80 }
  validates :key, presence: true, uniqueness: { scope: :tenant_id }, length: { maximum: 120 }

  before_validation :normalize_key

  scope :ordered, -> { order(:category, :name, :id) }

  private

  def normalize_key
    self.key = key.to_s.strip
    self.category = category.to_s.strip.presence || "general"
  end
end
