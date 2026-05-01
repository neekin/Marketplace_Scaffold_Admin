# frozen_string_literal: true

class AdminNotificationBroadcaster
  class UserScopedBroadcaster
    def info(user, message, description = nil, **options)
      AdminNotificationBroadcaster.info(user, message, description, **options)
    end

    def success(user, message, description = nil, **options)
      AdminNotificationBroadcaster.success(user, message, description, **options)
    end

    def warning(user, message, description = nil, **options)
      AdminNotificationBroadcaster.warning(user, message, description, **options)
    end

    def error(user, message, description = nil, **options)
      AdminNotificationBroadcaster.error(user, message, description, **options)
    end
  end

  class << self
    def broadcast_to_user(user = nil, message = nil, description = nil, **options)
      return UserScopedBroadcaster.new if user.nil? && message.nil?

      type = options.delete(:type) || "info"
      deliver(
        user: user,
        type: type,
        message: message,
        description: description,
        **options
      )
    end

    def info(user, message, description = nil, **options)
      deliver(user: user, type: "info", message: message, description: description, **options)
    end

    def success(user, message, description = nil, **options)
      deliver(user: user, type: "success", message: message, description: description, **options)
    end

    def warning(user, message, description = nil, **options)
      deliver(user: user, type: "warning", message: message, description: description, **options)
    end

    def error(user, message, description = nil, **options)
      deliver(user: user, type: "error", message: message, description: description, **options)
    end

    private

    def deliver(user:, type:, message:, description: nil, duration: 4.5, key: nil, path: nil)
      AdminNotificationsChannel.broadcast_to(user, {
        type: type,
        key: key,
        message: message,
        description: description,
        duration: duration,
        path: path
      }.compact)
    end
  end
end
