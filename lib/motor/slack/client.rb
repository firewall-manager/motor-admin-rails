# frozen_string_literal: true

module Motor
  module Slack
    # Slack客户端模块
    # 负责与Slack API的交互
    module Client
      # Slack API基础URL
      BASE_API_URL = 'https://slack.com/api'
      # 发送消息端点
      POST_MESSAGE_ENPOINT = "#{BASE_API_URL}/chat.postMessage"
      # 加载对话端点
      LOAD_CONVERSATIONS_ENPOINT = "#{BASE_API_URL}/conversations.list"
      # 加载用户端点
      LOAD_USERS_ENPOINT = "#{BASE_API_URL}/users.list"
      # 发送文件端点
      SEND_FILE_ENPOINT = "#{BASE_API_URL}/files.upload"

      # API错误异常
      ApiError = Class.new(StandardError)

      module_function

      # 发送消息
      # @param params [Hash] 消息参数
      # @return [Hash] API响应
      def send_message(params = {})
        resp = Motor::NetHttpUtils.post(POST_MESSAGE_ENPOINT, params.merge(token: auth_token))

        parse_json_response_or_throw_error(resp)
      end

      # 发送文件
      # @param params [Hash] 文件参数
      # @return [Hash] API响应
      def send_file(params = {})
        content = params.delete(:content)
        body = { content: content }.to_query

        resp = Motor::NetHttpUtils.post(SEND_FILE_ENPOINT, params.merge(token: auth_token), {}, body)

        parse_json_response_or_throw_error(resp)
      end

      # 加载对话列表
      # @param params [Hash] 查询参数
      # @return [Hash] API响应
      def load_conversations(params = {})
        resp = Motor::NetHttpUtils.get(LOAD_CONVERSATIONS_ENPOINT, params.merge(token: auth_token))

        parse_json_response_or_throw_error(resp)
      end

      # 加载用户列表
      # @param params [Hash] 查询参数
      # @return [Hash] API响应
      def load_users(params = {})
        resp = Motor::NetHttpUtils.get(LOAD_USERS_ENPOINT, params.merge(token: auth_token))

        parse_json_response_or_throw_error(resp)
      end

      # 解析JSON响应或抛出错误
      # @param resp [Net::HTTPResponse] HTTP响应
      # @return [Hash] 解析后的数据
      # @raise [ApiError] 当API返回错误时
      def parse_json_response_or_throw_error(resp)
        data = JSON.parse(resp.body)

        raise ApiError, resp.body unless data['ok']

        data
      end

      # 获取认证令牌
      # @return [String] 认证令牌
      def auth_token
        return ENV['SLACK_AUTH_TOKEN'] unless defined?(Motor::EncryptedConfig)

        config = Motor::EncryptedConfig.find_by(key: EncryptedConfig::SLACK_CREDENTIALS_KEY)

        return '' unless config

        config.value[:api_key]
      end
    end
  end
end
