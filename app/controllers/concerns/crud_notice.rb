# frozen_string_literal: true

module CrudNotice
  extend ActiveSupport::Concern

  SUCCESS_TEMPLATES = {
    create: "%{resource}创建成功",
    update: "%{resource}更新成功",
    destroy: "%{resource}删除成功"
  }.freeze

  FAILURE_TEMPLATES = {
    create: "%{resource}创建失败，请稍后重试",
    update: "%{resource}更新失败，请稍后重试",
    destroy: "%{resource}删除失败，请稍后重试"
  }.freeze

  FLASH_KEY_BY_LEVEL = {
    success: :success,
    notice: :notice,
    warning: :warning,
    info: :info,
    alert: :alert,
    error: :alert
  }.freeze

  def redirect_with_crud_notice(path, action:, resource:, level: :success, message: nil, **options)
    flash_key = FLASH_KEY_BY_LEVEL.fetch(level.to_sym, :notice)
    flash_message = message.presence || crud_notice_message(action:, resource:, level:)

    redirect_to path, { flash_key => flash_message }.merge(options)
  end

  def crud_notice_message(action:, resource:, level: :success)
    template =
      if %i[alert error].include?(level.to_sym)
        FAILURE_TEMPLATES.fetch(action.to_sym)
      else
        SUCCESS_TEMPLATES.fetch(action.to_sym)
      end

    format(template, resource: resource)
  end
end
