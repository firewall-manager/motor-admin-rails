# frozen_string_literal: true

module Motor
  # 网络 HTTP 工具模块，提供 HTTP 请求的便捷方法
  module NetHttpUtils
    module_function

    # 发送 GET 请求
    def get(url, params = {}, headers = {}, _body = nil)
      request = build_request(Net::HTTP::Get, url, params, headers, nil)

      execute_request(request)
    end

    # 发送 POST 请求
    def post(url, params = {}, headers = {}, body = '')
      request = build_request(Net::HTTP::Post, url, params, headers, body)

      execute_request(request)
    end

    # 发送 PUT 请求
    def put(url, params = {}, headers = {}, body = '')
      request = build_request(Net::HTTP::Put, url, params, headers, body)

      execute_request(request)
    end

    # 发送 DELETE 请求
    def delete(url, params = {}, headers = {}, body = '')
      request = build_request(Net::HTTP::Delete, url, params, headers, body)

      execute_request(request)
    end

    # 构建 HTTP 请求对象
    def build_request(method_class, url, params, headers, body)
      uri = URI(url)
      # 如果有参数，添加到查询字符串
      uri.query = params.to_query if params.present?

      request = method_class.new(uri)
      # 如果有请求体，设置请求体
      request.body = body if body.present?
      # 设置请求头
      headers.each { |key, value| request[key] = value }

      request
    end

    # 执行 HTTP 请求
    def execute_request(request)
      uri = request.uri

      # 根据端口判断是否使用 SSL
      Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.port == 443) do |http|
        http.request(request)
      end
    end
  end
end
