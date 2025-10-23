# frozen_string_literal: true

module Motor
  # 当前用户方法模块，提供统一的用户获取功能
  module CurrentUserMethod
    # 获取当前用户，支持多种认证方式
    def current_user
      @current_user ||=
        if defined?(current_admin)
          # 优先尝试获取管理员用户
          current_admin
        elsif defined?(current_admin_user)
          # 如果允许公开访问且没有管理员用户，返回公共用户
          return Motor::AdminUser.public if current_admin_user.nil? && Motor.with_public_access?

          # 返回管理员用户
          current_admin_user
        elsif defined?(super)
          # 调用父类的 current_user 方法
          super
        end
    end
  end
end
