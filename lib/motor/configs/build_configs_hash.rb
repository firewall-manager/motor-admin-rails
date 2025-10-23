# frozen_string_literal: true

module Motor
  module Configs
    # 构建配置哈希模块
    # 负责将各种配置数据组装成统一的哈希格式
    module BuildConfigsHash
      module_function

      # 构建完整的配置哈希
      # @return [Hash] 包含所有配置数据的哈希
      def call
        cache_keys = LoadFromCache.load_cache_keys

        normalize_hash(
          engine_version: Motor::VERSION,
          file_version: cache_keys.values.compact.max.to_time,
          resources: build_resources_hash(cache_keys[:resources]),
          configs: build_configs_hash(cache_keys[:configs]),
          queries: build_queries_hash(cache_keys[:queries]),
          dashboards: build_dashboards_hash(cache_keys[:dashboards]),
          forms: build_forms_hash(cache_keys[:forms]),
          alerts: build_alerts_hash(cache_keys[:alerts]),
          api_configs: build_api_configs_hash(cache_keys[:api_configs])
        )
      end

      # 构建查询配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 查询配置数组
      def build_queries_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_queries(cache_key: cache_key).sort_by(&:id).map do |query|
          query.slice(%i[id name sql_body description preferences])
               .merge(tags: query.tags.map(&:name), updated_at: query.updated_at.to_time)
        end
      end

      # 构建仪表板配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 仪表板配置数组
      def build_dashboards_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_dashboards(cache_key: cache_key).sort_by(&:id).map do |dashboard|
          dashboard.slice(%i[id title description preferences])
                   .merge(tags: dashboard.tags.map(&:name), updated_at: dashboard.updated_at.to_time)
        end
      end

      # 构建警报配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 警报配置数组
      def build_alerts_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_alerts(cache_key: cache_key).sort_by(&:id).map do |alert|
          alert.slice(%i[id name query_id to_emails is_enabled description preferences])
               .merge(tags: alert.tags.map(&:name), updated_at: alert.updated_at.to_time)
        end
      end

      # 构建表单配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 表单配置数组
      def build_forms_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_forms(cache_key: cache_key).sort_by(&:id).map do |form|
          form.slice(%i[id name http_method api_path description preferences api_config_name])
              .merge(tags: form.tags.map(&:name), updated_at: form.updated_at.to_time)
        end
      end

      # 构建API配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] API配置数组
      def build_api_configs_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_api_configs(cache_key: cache_key).sort_by(&:id).map do |config|
          config.slice(%i[id name url preferences description]).merge(updated_at: config.updated_at.to_time)
        end
      end

      # 构建基础配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 基础配置数组
      def build_configs_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_configs(cache_key: cache_key).sort_by(&:key).map do |config|
          {
            key: config.key,
            value: config.value,
            updated_at: config.updated_at.to_time
          }
        end
      end

      # 构建资源配置哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 资源配置数组
      def build_resources_hash(cache_key = nil)
        Motor::Configs::LoadFromCache.load_resources(cache_key: cache_key).sort_by(&:name).map do |resource|
          {
            name: resource.name,
            preferences: resource.preferences,
            updated_at: resource.updated_at.to_time
          }
        end
      end

      # 标准化哈希值，确保所有键都是字符串格式
      # @param value [Object] 要标准化的值
      # @return [Object] 标准化后的值
      def normalize_hash(value)
        case value
        when Hash, ActiveSupport::HashWithIndifferentAccess
          value.to_h.stringify_keys.transform_values { |v| normalize_hash(v) }
        when Array
          value.map { |e| normalize_hash(e) }
        else
          value
        end
      end
    end
  end
end
