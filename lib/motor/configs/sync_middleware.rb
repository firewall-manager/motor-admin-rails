# frozen_string_literal: true

module Motor
  module Configs
    # 同步中间件类
    # 负责处理配置同步的HTTP请求
    class SyncMiddleware
      # 密钥未指定异常
      KeyNotSpecified = Class.new(StandardError)
      # 未认证异常
      NotAuthenticated = Class.new(StandardError)

      # 初始化中间件
      # @param app [Object] Rack应用
      def initialize(app)
        @app = app
      end

      # 处理HTTP请求
      # @param env [Hash] Rack环境哈希
      # @return [Array] HTTP响应数组
      def call(env)
        if env['PATH_INFO'] == Motor::Configs::SYNC_API_PATH
          authenticate!(env['HTTP_X_AUTHORIZATION'])

          case env['REQUEST_METHOD']
          when 'GET'
            respond_with_configs
          when 'POST'
            input = env['rack.input']
            input.rewind
            sync_configs(input.read)
          else
            @app.call(env)
          end
        else
          @app.call(env)
        end
      rescue NotAuthenticated
        [403, {}, ['Invalid synchronization API key']]
      rescue KeyNotSpecified
        [404, {}, ['Set `MOTOR_SYNC_API_KEY` environment variable in order to sync configs']]
      end

      private

      # 认证请求
      # @param token [String] 认证令牌
      # @raise [KeyNotSpecified] 当同步访问密钥未设置时
      # @raise [NotAuthenticated] 当认证失败时
      def authenticate!(token)
        raise KeyNotSpecified if Motor::Configs::SYNC_ACCESS_KEY.blank?
        raise NotAuthenticated if token.blank?

        is_token_valid =
          ActiveSupport::SecurityUtils.secure_compare(
            Digest::SHA256.hexdigest(token),
            Digest::SHA256.hexdigest(Motor::Configs::SYNC_ACCESS_KEY)
          )

        raise NotAuthenticated unless is_token_valid
      end

      # 响应配置数据
      # @return [Array] HTTP响应数组
      def respond_with_configs
        [
          200,
          { 'Content-Type' => 'application/json' },
          [Motor::Configs::BuildConfigsHash.call.to_json]
        ]
      rescue StandardError => e
        [500, {}, [e.message]]
      end

      # 同步配置
      # @param body [String] 请求体
      # @return [Array] HTTP响应数组
      def sync_configs(body)
        configs_hash = JSON.parse(body)

        Motor::Configs::SyncFromHash.call(configs_hash)

        [200, {}, []]
      rescue StandardError => e
        [500, {}, [e.message]]
      end
    end
  end
end
