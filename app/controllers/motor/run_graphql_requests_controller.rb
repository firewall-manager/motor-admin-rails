# frozen_string_literal: true

module Motor
  # GraphQL 请求执行控制器，处理 GraphQL 请求的执行
  class RunGraphqlRequestsController < ApiBaseController
    # JWT 令牌生存时间
    JWT_TTL = 2.hours

    # 包装参数，将参数包装在 :data 键下
    wrap_parameters :data

    # 创建并执行 GraphQL 请求
    def create
      respond_with_result
    end

    private

    # 响应 GraphQL 请求结果
    def respond_with_result
      # 执行 GraphQL 请求
      response = Motor::ApiConfigs.run_grapql(find_or_initialize_api_config,
                                              query: request_params[:query],
                                              variables: request_params[:variables],
                                              headers: { 'Authorization' => "Bearer #{current_user_jwt}" })
      # 复制响应头（排除传输编码）
      response.to_hash.each do |key, (value)|
        next if key.casecmp('transfer-encoding').zero?

        headers[key] = value
      end

      # 设置响应体和状态码
      self.response_body = response.body
      self.status = response.code.to_i
    end

    # 查找或初始化 API 配置
    def find_or_initialize_api_config
      Motor::ApiConfig.find_by(name: request_params[:api_config_name]) ||
        Motor::ApiConfig.new(url: request_params[:api_config_name])
    end

    # 获取当前用户的 JWT 令牌
    def current_user_jwt
      return '' unless defined?(JWT)
      return '' unless current_user

      # 构建 JWT 载荷
      payload = { uid: current_user.id, email: current_user.email, exp: JWT_TTL.from_now.to_i }

      # 编码 JWT 令牌
      JWT.encode(payload, Rails.application.credentials.secret_key_base)
    end

    # 允许的请求参数
    def request_params
      params.require(:data).permit!
    end
  end
end
