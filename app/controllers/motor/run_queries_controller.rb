# frozen_string_literal: true

module Motor
  # 查询执行控制器，处理 SQL 查询的执行和结果返回
  class RunQueriesController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下
    wrap_parameters :data

    # 加载和授权查询资源，只对 show 操作生效，不作为父资源
    load_and_authorize_resource :query, only: :show, parent: false

    # 创建前构建查询对象
    before_action :build_query, only: :create
    # 对创建操作进行授权
    authorize_resource :query, only: :create

    # 显示查询结果
    def show
      render_result
    end

    # 创建并执行查询
    def create
      render_result
    end

    private

    # 渲染查询结果
    def render_result
      # 授权查询访问
      authorize_queries!(@query)

      # 执行查询
      query_result = Queries::RunQuery.call(@query, variables_hash: variables_params.to_unsafe_h,
                                                    limit: params[:limit].presence,
                                                    filters: filter_params)

      if query_result.error
        # 如果有错误，返回错误响应
        render json: { errors: [{ detail: query_result.error }] }, status: :unprocessable_entity
      else
        # 返回查询结果
        render json: query_result_hash(query_result)
      end
    end

    # 授权查询访问，检查嵌套查询的权限
    def authorize_queries!(query)
      # 扫描 SQL 中的嵌套查询
      query.sql_body.to_s.scan(/query_\d+/).each do |name|
        # 检查每个嵌套查询的访问权限
        Motor::Query.accessible_by(current_ability).find(name.split('_').last)
      end
    end

    # 获取当前用户变量
    def current_user_variables
      return {} unless current_user

      # 提取用户 ID 和邮箱，转换为查询变量格式
      current_user
        .attributes
        .slice('id', 'email')
        .transform_keys { |key| "current_user_#{key}" }
        .compact
    end

    # 构建查询结果哈希
    def query_result_hash(query_result)
      {
        data: query_result.data,
        meta: {
          columns: query_result.columns
        }
      }
    end

    # 构建查询对象
    def build_query
      @query = Motor::Queries::Persistance.build_from_params(query_params)
    end

    # 允许的查询参数
    def query_params
      params.require(:data).permit(:sql_body, preferences: {})
    end

    # 获取变量参数
    def variables_params
      params.fetch(:variables, {}).merge(current_user_variables)
    end

    # 获取过滤参数
    def filter_params
      (params[:filter] || params[:filters])&.to_unsafe_h
    end
  end
end
