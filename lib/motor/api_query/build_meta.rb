# frozen_string_literal: true

module Motor
  module ApiQuery
    # 构建元数据模块，处理查询结果的元数据信息
    module BuildMeta
      module_function

      # 构建查询元数据
      def call(rel, params)
        meta = {}

        # 如果需要计数信息
        if params[:meta].to_s.include?('count')
          # 移除限制、偏移和排序，只选择主键进行计数
          meta[:count] =
            rel.limit(nil).offset(nil).reorder(nil).select(rel.klass.arel_table[rel.klass.primary_key]).count
        end

        meta
      end
    end
  end
end
