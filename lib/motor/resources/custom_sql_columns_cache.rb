# frozen_string_literal: true

module Motor
  module Resources
    # 自定义SQL列缓存模块
    # 负责缓存SQL查询的列信息，避免重复执行SQL查询来获取列信息
    # 主要用于自定义SQL查询时动态获取列结构
    module CustomSqlColumnsCache
      # 内存缓存存储，限制大小为5MB
      # 用于缓存SQL查询的列信息，提高性能
      CACHE_STORE = ActiveSupport::Cache::MemoryStore.new(size: 5.megabytes)

      module_function

      # 获取SQL查询的列信息
      # 如果缓存中存在则直接返回，否则执行查询并缓存结果
      # @param sql [String] SQL查询语句
      # @return [Array] 列信息数组，包含列名、类型等信息
      def call(sql)
        # 使用SQL语句的哈希值作为缓存键
        CACHE_STORE.fetch(sql.hash) do
          # 执行查询获取列信息，limit设为0避免返回数据只获取结构
          Queries::RunQuery.call(Query.new(sql_body: sql), limit: 0).columns || []
        end
      end
    end
  end
end
