# frozen_string_literal: true

module Motor
  module Configs
    # 从缓存加载配置模块
    # 负责从缓存中加载各种配置数据
    module LoadFromCache
      # 缓存哈希存储
      CACHE_HASH = ActiveSupport::HashWithIndifferentAccess.new

      module_function

      # 加载所有配置数据
      # @return [Hash] 包含所有配置数据的哈希
      def call
        cache_keys = load_cache_keys

        {
          configs: load_configs(cache_key: cache_keys[:configs]),
          resources: load_resources(cache_key: cache_keys[:resources]),
          queries: load_queries(cache_key: cache_keys[:queries]),
          dashboards: load_dashboards(cache_key: cache_keys[:dashboards]),
          alerts: load_alerts(cache_key: cache_keys[:alerts]),
          forms: load_forms(cache_key: cache_keys[:forms])
        }
      end

      # 加载基础配置
      # @param cache_key [String, nil] 缓存键
      # @return [ActiveRecord::Relation] 配置记录集合
      def load_configs(cache_key: nil)
        maybe_fetch_from_cache('configs', cache_key) do
          Motor::Config.all.load
        end
      end

      # 加载资源配置
      # @param cache_key [String, nil] 缓存键
      # @return [ActiveRecord::Relation] 资源记录集合
      def load_resources(cache_key: nil)
        maybe_fetch_from_cache('resources', cache_key) do
          Motor::Resource.all.load
        end
      end

      # 加载查询配置
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [ActiveRecord::Relation] 查询记录集合
      def load_queries(cache_key: nil, current_ability: nil)
        maybe_fetch_from_cache('queries', cache_key) do
          rel = Motor::Query.all.active.preload(:tags)
          rel = rel.accessible_by(current_ability) if current_ability

          rel.load
        end
      end

      # 加载仪表板配置
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [ActiveRecord::Relation] 仪表板记录集合
      def load_dashboards(cache_key: nil, current_ability: nil)
        maybe_fetch_from_cache('dashboards', cache_key) do
          rel = Motor::Dashboard.all.active.preload(:tags)
          rel = rel.accessible_by(current_ability) if current_ability

          rel.load
        end
      end

      # 加载警报配置
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [ActiveRecord::Relation] 警报记录集合
      def load_alerts(cache_key: nil, current_ability: nil)
        maybe_fetch_from_cache('alerts', cache_key) do
          rel = Motor::Alert.all.active.preload(:tags)
          rel = rel.accessible_by(current_ability) if current_ability

          rel.load
        end
      end

      # 加载表单配置
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [ActiveRecord::Relation] 表单记录集合
      def load_forms(cache_key: nil, current_ability: nil)
        maybe_fetch_from_cache('forms', cache_key) do
          rel = Motor::Form.all.active.preload(:tags)
          rel = rel.accessible_by(current_ability) if current_ability

          rel.load
        end
      end

      # 加载API配置
      # @param cache_key [String, nil] 缓存键
      # @return [ActiveRecord::Relation] API配置记录集合
      def load_api_configs(cache_key: nil)
        maybe_fetch_from_cache('forms', cache_key) do
          Motor::ApiConfig.all.active.load
        end
      end

      # 从缓存中获取数据，如果缓存不存在则执行块并缓存结果
      # @param type [String] 缓存类型
      # @param cache_key [String, nil] 缓存键
      # @yield 当缓存不存在时执行的块
      # @return [Object] 缓存的数据或块执行结果
      def maybe_fetch_from_cache(type, cache_key)
        return yield unless cache_key

        if CACHE_HASH[type] && CACHE_HASH[type][:key] == cache_key
          CACHE_HASH[type][:value]
        else
          result = yield

          CACHE_HASH[type] = { key: cache_key, value: result }

          result
        end
      end

      # 加载缓存键
      # @return [Hash] 缓存键哈希
      def load_cache_keys
        result = ActiveRecord::Base.connection.exec_query(cache_keys_sql).rows

        result.to_h.with_indifferent_access
      end

      # 生成缓存键SQL查询
      # @return [String] SQL查询字符串
      def cache_keys_sql
        [
          Motor::Config.select("'configs', MAX(updated_at)").to_sql,
          Motor::Resource.select("'resources', MAX(updated_at)").to_sql,
          Motor::Dashboard.select("'dashboards', MAX(updated_at)").to_sql,
          Motor::Alert.select("'alerts', MAX(updated_at)").to_sql,
          Motor::Query.select("'queries', MAX(updated_at)").to_sql,
          Motor::Form.select("'forms', MAX(updated_at)").to_sql,
          Motor::ApiConfig.select("'api_configs', MAX(updated_at)").to_sql
        ].join(' UNION ')
      end
    end
  end
end
