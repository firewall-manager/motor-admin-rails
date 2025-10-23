# frozen_string_literal: true

module Motor
  # API 配置模块，处理外部 API 请求的执行
  module ApiConfigs
    # 支持的 HTTP 方法
    METHODS = %w[get post put delete].freeze

    # 默认请求头
    DEFAULT_HEADERS = { 'Content-Type' => 'application/json' }.freeze

    # 无效 HTTP 方法异常
    InvalidHttpMethod = Class.new(StandardError)

    module_function

    # 执行 API 请求
    def run(api_config, method: nil, path: nil, body: nil, params: {}, headers: {})
      # 默认使用 GET 方法
      method ||= 'get'

      # 验证 HTTP 方法是否支持
      raise InvalidHttpMethod unless METHODS.include?(method.downcase)

      # 执行 HTTP 请求
      Motor::NetHttpUtils.public_send(
        method.downcase.to_sym,
        api_config.url.to_s.sub(%r{/?\z}, '/') + path.delete_prefix('/'),
        params,
        DEFAULT_HEADERS.merge(headers).merge(api_config.headers),
        body&.to_json
      )
    end

    # 执行 GraphQL 请求
    def run_grapql(api_config, query:, variables: {}, headers: {})
      # 构建 GraphQL 请求体
      body = {
        query: query,
        variables: variables.merge(form_data: variables)
      }

      # 发送 POST 请求
      Motor::NetHttpUtils.post(
        api_config.url,
        {},
        DEFAULT_HEADERS.merge(headers).merge(api_config.headers),
        body.to_json
      )
    end
  end
end
