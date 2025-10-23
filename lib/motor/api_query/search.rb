# frozen_string_literal: true

module Motor
  module ApiQuery
    # 搜索模块，处理查询的全文搜索功能
    module Search
      # 字符串列类型
      STRING_COLUMN_TYPES = %i[text string citext].freeze
      # 数字列类型
      NUMBER_COLUMN_TYPES = %i[integer float].freeze

      module_function

      # 应用搜索到关联对象
      def call(rel, keyword)
        return rel if keyword.blank?

        # 获取过滤条件
        filters = fetch_filters(rel, keyword)

        # 构建 Arel OR 查询
        arel_where = build_arel_or_query(filters)

        # 应用 WHERE 条件
        rel.where(arel_where)
      end

      # 获取过滤条件
      def fetch_filters(rel, keyword)
        klass = rel.klass

        # 查找可搜索的列
        selected_columns = find_searchable_columns(klass)

        # 构建 Arel 过滤条件
        build_arel_filters(klass, selected_columns, keyword)
      end

      # 构建 Arel 过滤条件
      def build_arel_filters(model, column_names, keyword)
        arel_table = model.arel_table

        column_names.map do |name|
          column_type = model.columns_hash[name]&.type

          next unless column_type

          if STRING_COLUMN_TYPES.include?(column_type)
            # 字符串类型：使用 LIKE 匹配
            arel_table[name].matches("%#{keyword}%")
          elsif NUMBER_COLUMN_TYPES.include?(column_type)
            # 数字类型：精确匹配（如果关键字以数字开头）
            arel_table[name].eq(keyword.to_f) if keyword.match?(/\A\d/)
          else
            # 其他类型：精确匹配
            arel_table[name].eq(keyword)
          end
        end.compact
      end

      # 构建 Arel OR 查询
      def build_arel_or_query(filter_array)
        filter_array.reduce(nil) do |acc, filter|
          # 第一个条件直接赋值
          next acc = filter unless acc

          # 后续条件使用 OR 连接
          acc.or(filter)
        end
      end

      # 查找可搜索的列
      def find_searchable_columns(model)
        # 尝试使用模型定义的可搜索列，否则使用默认查找
        model.try(:motor_searchable_columns) || Motor::BuildSchema::FindSearchableColumns.call(model)
      end
    end
  end
end
