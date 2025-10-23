# frozen_string_literal: true

module Motor
  # 会话控制器，处理用户会话管理
  class SessionsController < ApiBaseController
    # 包含 Cookie 支持
    include ActionController::Cookies

    # 跳过授权检查
    skip_authorization_check

    # 显示当前会话信息
    def show
      # 渲染当前用户的邮箱和 ID
      render json: {
        current_user_email: current_user&.email,
        current_user_id: current_user&.id
      }
    end

    # 销毁会话（登出）
    def destroy
      # 清除会话数据
      session.clear
      # 清除 Cookie
      cookies.clear

      # 返回成功状态
      head :ok
    end
  end
end
