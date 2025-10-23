# frozen_string_literal: true

module Motor
  module BuildSchema
    # 查找可搜索列模块，为模型确定可搜索的列
    module FindSearchableColumns
      # 选择列的数量
      SELECT_COLUMNS_AMOUNT = 2
      # 可搜索的列类型
      COLUMN_TYPES = BuildSchema::SEARCHABLE_COLUMN_TYPES

      module_function

      # 获取模型的可搜索列
      # 为模型选择最适合搜索的列（用于搜索功能）
      # @param model [Class] ActiveRecord 模型类
      # @return [Array<String>] 可搜索的列名数组（包含主键）
      def call(model)
        # 查找可搜索的列
        columns = find_searchable_columns(model)

        # 优先选择匹配显示名称的列（如 name、title 等）
        selected_columns =
          columns.grep(BuildSchema::FindDisplayColumn::DISPLAY_NAME_REGEXP).presence

        # 如果没有匹配的，选择前几个列
        selected_columns ||= columns.first(SELECT_COLUMNS_AMOUNT)

        # 返回主键和选中的列
        ([model.primary_key] + selected_columns).compact.sort
      end

      # 查找可搜索的列
      # 从模型中筛选出适合搜索的列
      # @param model [Class] ActiveRecord 模型类
      # @return [Array<String>] 可搜索的列名数组
      def find_searchable_columns(model)
        model.columns.map do |column|
          # 只选择可搜索的列类型（字符串、文本等）
          next unless column.type.in?(COLUMN_TYPES)
          # 排除数组类型列（不支持搜索）
          next if column.try(:array?)
          # 排除包含验证器的列（通常是枚举，不适合搜索）
          next if model.validators_on(column.name).any?(ActiveModel::Validations::InclusionValidator)

          column.name
        end.compact
      end
    end
  end
end
