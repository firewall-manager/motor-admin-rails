# frozen_string_literal: true

module Motor
  module Alerts
    # 计划警报缓存模块，管理警报的缓存和查询
    module ScheduledAlertsCache
      # 缓存存储（5MB 内存缓存）
      CACHE_STORE = ActiveSupport::Cache::MemoryStore.new(size: 5.megabytes)

      module_function

      # 获取所有活跃且启用的警报
      def all
        # 静默数据库日志以减少噪音
        ActiveRecord::Base.logger.silence do
          # 使用最大更新时间作为缓存键
          cache_key = Motor::Alert.all.maximum(:updated_at)

          # 如果没有警报，返回空数组
          return [] if cache_key.nil?

          # 从缓存获取或查询数据库
          CACHE_STORE.fetch(cache_key) do
            # 清除旧缓存
            clear

            # 获取所有活跃且启用的警报
            Motor::Alert.all.active.enabled.to_a
          end
        end
      end

      # 清除缓存
      def clear
        CACHE_STORE.clear
      end
    end
  end
end
