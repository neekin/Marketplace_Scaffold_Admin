# frozen_string_literal: true

class AdminPagePolicy < ApplicationPolicy
  def dashboard?
    allow_permission?("dashboard:view")
  end

  def orders?
    allow_permission?("orders:view")
  end

  def customers?
    allow_permission?("customers:view")
  end

  def channels?
    allow_permission?("channels:view")
  end

  def analysis?
    allow_permission?("analysis:view")
  end

  def settings?
    allow_permission?("settings:view")
  end

  def update_minio?
    allow_permission?("settings:manage")
  end

  def notification_preview?
    allow_permission?("settings:manage")
  end
end
