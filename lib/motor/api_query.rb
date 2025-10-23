# frozen_string_literal: true

module Motor
  # API 查询模块，处理查询参数的解析和应用
  module ApiQuery
    module_function

    # 应用查询参数到关联对象
    def call(rel, params)
      # 应用排序
      rel = ApiQuery::Sort.call(rel, params[:sort] || params[:order])
      # 应用分页
      rel = ApiQuery::Paginate.call(rel, params[:page])
      # 应用过滤
      rel = ApiQuery::Filter.call(rel, params[:filter] || params[:filters])
      # 应用作用域
      rel = ApiQuery::ApplyScope.call(rel, params[:scope])

      # 应用搜索并返回结果
      ApiQuery::Search.call(rel, params[:q] || params[:search] || params[:query])
    end
  end
end

require_relative './api_query/sort'
require_relative './api_query/paginate'
require_relative './api_query/filter'
require_relative './api_query/search'
require_relative './api_query/apply_scope'
require_relative './api_query/build_meta'
require_relative './api_query/build_json'
