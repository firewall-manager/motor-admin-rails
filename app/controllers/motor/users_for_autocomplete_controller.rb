# frozen_string_literal: true

module Motor
  # 用户自动完成控制器，为前端提供用户邮箱列表用于自动完成
  class UsersForAutocompleteController < ApiBaseController
    # 获取用户邮箱列表
    def index
      # 授权创建笔记的权限
      authorize!(:create, Motor::Note)

      # 渲染用户邮箱列表的 JSON 响应
      render json: { data: user_emails }
    end

    private

    # 获取用户邮箱列表
    def user_emails
      # 按优先级查找用户类
      user_class   = Motor::AdminUser if defined?(Motor::AdminUser)
      user_class ||= AdminUser if defined?(AdminUser)
      user_class ||= User if defined?(User)

      # 如果找到用户类，返回去重的邮箱列表（限制100个）
      return user_class.distinct.limit(100).pluck(:email) if user_class

      # 如果没有找到用户类，返回空数组
      []
    end
  end
end
