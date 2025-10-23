# frozen_string_literal: true

module Motor
  module ApiQuery
    # 分页模块，处理查询结果的分页
    module Paginate
      # 每页最大记录数
      MAX_PER_PAGE = 500

      module_function

      # 应用分页到关联对象
      def call(rel, params)
        params ||= {}

        # 设置限制（不超过最大值）
        rel = rel.limit([MAX_PER_PAGE, (params[:limit] || MAX_PER_PAGE).to_i].min)

        # 应用偏移量
        rel.offset(params[:offset].to_i)
      end
    end
  end
end
