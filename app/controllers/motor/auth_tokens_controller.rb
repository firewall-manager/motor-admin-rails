# frozen_string_literal: true

module Motor
  # 认证令牌控制器，处理 JWT 令牌的生成
  class AuthTokensController < ApiBaseController
    # 通用令牌生存时间
    GENERIC_TOKEN_TTL = 2.hours

    # 跳过授权检查
    skip_authorization_check

    # 创建认证令牌
    def create
      # 如果没有当前用户，返回空响应
      return render json: {} unless current_user

      if defined?(Devise::JWT)
        # 如果使用 Devise JWT，使用 Devise 方式响应
        respond_with_devise_jwt
      elsif defined?(JWT)
        # 如果使用通用 JWT，使用通用方式响应
        respond_with_generic_jwt
      else
        # 如果没有 JWT 支持，返回空响应
        render json: {}
      end
    end

    private

    # 使用 Devise JWT 响应
    def respond_with_devise_jwt
      # 设置 Warden 用户
      warden.set_user(current_user)

      # 渲染 Devise JWT 令牌
      render json: { token: request.env['warden-jwt_auth.token'] }
    end

    # 使用通用 JWT 响应
    def respond_with_generic_jwt
      # 构建 JWT 载荷
      payload = { uid: current_user.id, exp: GENERIC_TOKEN_TTL.from_now.to_i }
      # 编码 JWT 令牌
      token = JWT.encode(payload, Rails.application.credentials.secret_key_base)

      # 渲染通用 JWT 令牌
      render json: { token: token }
    end
  end
end
