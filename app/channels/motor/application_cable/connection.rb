# frozen_string_literal: true

module Motor
  module ApplicationCable
    # WebSocket 连接类，处理用户认证和连接建立
    class Connection < defined?(ActionCable) ? ActionCable::Connection::Base : Object
      # 如果 ActionCable 可用，则通过 current_user 标识连接
      identified_by :current_user if defined?(ActionCable)

      # 建立连接时设置当前用户
      def connect
        self.current_user = find_verified_user
      end

      private

      # 查找已验证的用户，支持多种认证方式
      def find_verified_user
        return unless env['warden']

        # 优先尝试获取管理员用户
        if env['warden'].respond_to?(:admin_user)
          env['warden'].admin_user
        elsif env['warden'].respond_to?(:admin)
          env['warden'].admin
        else
          # 最后尝试获取普通用户
          env['warden'].user
        end
      end
    end
  end
end
