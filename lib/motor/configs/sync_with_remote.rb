# frozen_string_literal: true

module Motor
  module Configs
    # 与远程服务器同步配置模块
    # 负责与远程服务器进行配置数据的双向同步
    module SyncWithRemote
      # 无法同步异常
      UnableToSync = Class.new(StandardError)
      # API未找到异常
      ApiNotFound = Class.new(StandardError)

      module_function

      # 与远程服务器同步配置
      # @param remote_url [String] 远程服务器URL
      # @param api_key [String] API密钥
      # @return [void]
      def call(remote_url, api_key)
        url = remote_url.delete_suffix('/') + Motor::Configs::SYNC_API_PATH

        sync_from_remote!(url, api_key)
        sync_to_remote!(url, api_key)
      end

      # 从远程服务器同步配置
      # @param remote_url [String] 远程服务器URL
      # @param api_key [String] API密钥
      # @raise [ApiNotFound] 当API未找到时
      # @raise [UnableToSync] 当同步失败时
      # @return [void]
      def sync_from_remote!(remote_url, api_key)
        response = Motor::NetHttpUtils.get(remote_url, {}, { 'X-Authorization' => api_key })

        raise ApiNotFound if response.is_a?(Net::HTTPNotFound)
        raise UnableToSync, [response.message, response.body].join(': ') unless response.is_a?(Net::HTTPSuccess)

        configs_hash = JSON.parse(response.body)

        Motor::Configs::SyncFromHash.call(configs_hash)
      end

      # 向远程服务器同步配置
      # @param remote_url [String] 远程服务器URL
      # @param api_key [String] API密钥
      # @raise [ApiNotFound] 当API未找到时
      # @raise [UnableToSync] 当同步失败时
      # @return [void]
      def sync_to_remote!(remote_url, api_key)
        configs_hash = Motor::Configs::BuildConfigsHash.call

        response = Motor::NetHttpUtils.post(
          remote_url,
          {},
          {
            'X-Authorization' => api_key,
            'Content-Type' => 'application/json'
          },
          configs_hash.to_json
        )

        raise ApiNotFound if response.is_a?(Net::HTTPNotFound)
        raise UnableToSync, [response.message, response.body].join(': ') unless response.is_a?(Net::HTTPSuccess)
      end
    end
  end
end
