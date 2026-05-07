# frozen_string_literal: true

class PermissionGate
  attr_reader :permission_key

  def initialize(permission_key)
    @permission_key = permission_key.to_s
  end
end
