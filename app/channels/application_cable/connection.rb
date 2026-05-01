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
      session_token = auth_payload[:session_token] || auth_payload["session_token"]
      user = User.find_by(id: user_id)

      return reject_unauthorized_connection if user.blank? || session_token.blank?
      return user if user.session_token_valid?(session_token)

      reject_unauthorized_connection
    end
  end
end
