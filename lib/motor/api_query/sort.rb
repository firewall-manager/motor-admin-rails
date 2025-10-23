# frozen_string_literal: true

module Motor
  module ApiQuery
    # 排序模块，处理查询结果的排序功能
    module Sort
      # 字段解析正则表达式（支持降序前缀）
      FIELD_PARSE_REGEXP = /\A(-)?(.*)\z/.freeze

      module_function

      # 应用排序到关联对象
      def call(rel, param)
        return rel if param.blank?

        # 构建 Arel 排序条件
        arel_order = build_arel_order(rel.klass, param)
        # 构建连接参数
        join_params = build_join_params(rel.klass, param)

        # 如果有连接参数，应用左连接
        rel = rel.left_joins(join_params) if join_params.present?

        # 应用排序
        rel.reorder(arel_order)
      end

      # 构建连接参数
      def build_join_params(_model, param)
        param.split(',').each_with_object({}) do |field, result|
          # 提取字段名（去除排序方向前缀）
          key = field[FIELD_PARSE_REGEXP, 2]
          # 分割路径
          *path, _ = key.split('.')

          # 构建嵌套哈希结构
          path.reduce(result) do |acc, fragment|
            hash = {}

            acc[fragment] = hash

            hash
          end
        end
      end

      # 构建 Arel 排序条件
      def build_arel_order(model, param)
        param.split(',').map do |field|
          # 解析方向和字段名
          direction, key = field.match(FIELD_PARSE_REGEXP).captures
          # 分割路径
          *path, field = key.split('.')

          # 通过反射获取目标模型
          reflection_model =
            path.reduce(model) do |acc, fragment|
              acc.reflections[fragment].klass
            end

          # 获取 Arel 列
          arel_column = reflection_model.arel_table[field]

          # 根据方向返回排序条件
          direction.present? ? arel_column.desc : maybe_add_null_last(model, arel_column.asc)
        end
      end

      # 可能添加 NULL 值处理（PostgreSQL 特有）
      def maybe_add_null_last(model, arel_direction)
        if arel_direction.respond_to?(:nulls_last) &&
           model.connection.class.name == 'ActiveRecord::ConnectionAdapters::PostgreSQLAdapter'
          # PostgreSQL 支持 NULLS LAST
          arel_direction.nulls_last
        else
          # 其他数据库直接返回
          arel_direction
        end
      end
    end
  end
end
