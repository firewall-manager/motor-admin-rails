# frozen_string_literal: true

module Motor
  # ActiveRecord 工具模块，提供数据库操作和 CSV 导出的实用方法
  module ActiveRecordUtils
    module_function

    # 重置模型的主键序列
    def reset_id_sequence!(model)
      case ActiveRecord::Base.connection.class.name
      when 'ActiveRecord::ConnectionAdapters::PostgreSQLAdapter'
        # PostgreSQL 数据库重置主键序列
        ActiveRecord::Base.connection.reset_pk_sequence!(model.table_name)
      else
        # 其他数据库重置序列
        ActiveRecord::Base.connection.reset_sequence!(model.table_name, 'id')
      end
    end

    # 为关联对象生成 CSV 数据
    def generate_csv_for_relation(relation, reset_limit: false)
      # 如果需要重置限制，则移除 limit 和 offset
      relation = relation.limit(nil).offset(nil) if reset_limit

      # 加载查询结果
      result = load_query_for_csv(relation)

      # 生成 CSV 格式数据
      CSV.generate do |csv|
        # 添加列标题
        csv << result.columns

        # 添加数据行
        result.rows.each { |row| csv << row }
      end
    end

    # 为 CSV 导出加载查询
    def load_query_for_csv(relation)
      # 获取模型的人类可读名称
      model_name = relation.klass.model_name.human(count: :many, default: relation.klass.name.titleize.pluralize)

      # 查找对应的导出查询
      query = Motor::Query.find_by(name: "Export #{model_name}")

      # 执行查询并返回结果
      relation.klass.connection.exec_query(query&.sql_body || relation.to_sql)
    end
  end
end

require_relative './active_record_utils/types'
require_relative './active_record_utils/fetch_methods'
require_relative './active_record_utils/defined_scopes_extension'
require_relative './active_record_utils/active_storage_links_extension'
require_relative './active_record_utils/active_storage_blob_patch'
require_relative './active_record_utils/active_record_filter'
require_relative './active_record_utils/active_record_connection_column_patch'
require_relative './active_record_utils/action_text_attribute_patch'
