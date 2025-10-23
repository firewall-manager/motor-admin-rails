# frozen_string_literal: true

module Motor
  module BuildSchema
    # 查找显示列模块，为模型选择合适的显示列
    module FindDisplayColumn
      # 优先显示列名称集合
      DISPLAY_NAMES = Set.new(
        %w[
          name
          full_name
          fullname
          last_name
          lastname
          first_name
          firstname
          fname
          lname
          sname
          company
          domain
          website
          title
          phone
          phone_number
          email
          phone
          filename
          file_name
          url
          make
          brand
          manufacturer
          model
          address
          code
        ]
      ).freeze

      # 显示名称匹配正则表达式
      DISPLAY_NAME_REGEXP = Regexp.new(Regexp.union(DISPLAY_NAMES.to_a).source, Regexp::IGNORECASE)

      module_function

      # 查找模型的显示列
      # 为模型选择最合适的显示列（用于在列表中显示记录）
      # @param model [Class] ActiveRecord 模型类
      # @return [String, nil] 选中的列名，如果没有合适的列则返回 nil
      def call(model)
        # 获取可用的列名
        column_names = fetch_column_names(model)

        # 选择合适的列名
        select_column_name(column_names)
      end

      # 选择列名
      # 根据优先级选择合适的显示列名
      # @param column_names [Array<String>] 可用的列名数组
      # @return [String, nil] 选中的列名
      def select_column_name(column_names)
        # 首先查找精确匹配的列名（最高优先级）
        name   = column_names.find { |column_name| column_name.in?(DISPLAY_NAMES) }
        # 然后查找正则匹配的列名（次优先级）
        name ||= column_names.find { |column_name| column_name.match?(DISPLAY_NAME_REGEXP) }

        name
      end

      # 获取列名
      # 从模型中提取可搜索的列名
      # @param model [Class] ActiveRecord 模型类
      # @return [Array<String>] 可搜索的列名数组
      def fetch_column_names(model)
        model.columns.map do |column|
          # 只选择可搜索的列类型（字符串、文本等）
          next unless column.type.in?(BuildSchema::SEARCHABLE_COLUMN_TYPES)
          # 排除数组类型列（不支持搜索）
          next if column.try(:array?)

          column.name
        end.compact
      end
    end
  end
end
