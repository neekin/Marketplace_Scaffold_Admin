# frozen_string_literal: true

module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = find_verified_user
    end

    private

    def find_verified_user
      auth_payload = cookies.encrypted[:admin_auth]
      return reject_unauthorized_connection if auth_payload.blank?

      user_id = auth_payload[:user_id] || auth_payload["user_id"]
      tenant_id = auth_payload[:tenant_id] || auth_payload["tenant_id"]
      session_token = auth_payload[:session_token] || auth_payload["session_token"]
      tenant = TenantResolver.resolve(request.host)

      return reject_unauthorized_connection if tenant.blank? || user_id.blank? || session_token.blank?

      user = User.find_by(id: user_id)
      return reject_unauthorized_connection if user.blank?
      return reject_unauthorized_connection if tenant_id.to_i != tenant.id && !user.super_admin?
      return reject_unauthorized_connection if user.tenant_id != tenant.id && !user.super_admin?
      return user if user.session_token_valid?(session_token)

      reject_unauthorized_connection
    end
  end
end
