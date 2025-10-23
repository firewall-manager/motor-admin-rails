# frozen_string_literal: true

module Motor
  # 查询控制器，处理 SQL 查询的配置和管理
  class QueriesController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权查询资源，只对指定操作生效
    load_and_authorize_resource :query, only: %i[index show update destroy]

    # 创建前构建查询对象
    before_action :build_query, only: :create
    # 对创建操作进行授权
    authorize_resource :query, only: :create

    # 获取查询列表
    def index
      # 渲染活跃查询的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@queries.active, params, current_ability) }
    end

    # 显示单个查询
    def show
      # 渲染单个查询的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@query, params, current_ability) }
    end

    # 创建新查询
    def create
      if Motor::Queries::Persistance.name_already_exists?(@query)
        # 如果名称已存在，返回错误响应
        render json: { errors: [{ source: 'name', detail: 'Name already exists' }] }, status: :unprocessable_entity
      else
        # 在事务中保存查询
        ApplicationRecord.transaction do
          # 分配或创建 API 配置
          Motor::Queries::Persistance.assign_or_create_api_config!(@query)
          @query.save!
        end

        # 写入配置文件
        Motor::Configs::WriteToFile.call

        # 渲染创建的查询 JSON 响应
        render json: { data: Motor::ApiQuery::BuildJson.call(@query, params, current_ability) }
      end
    rescue ActiveRecord::RecordNotUnique
      # 如果记录不唯一，重试
      retry
    end

    # 更新查询
    def update
      # 从参数更新查询
      Motor::Queries::Persistance.update_from_params!(@query, query_params)
      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染更新后的查询 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@query, params, current_ability) }
    rescue Motor::Queries::Persistance::NameAlreadyExists
      # 处理名称已存在错误
      render json: { errors: [{ source: 'name', detail: 'Name already exists' }] }, status: :unprocessable_entity
    end

    # 删除查询（软删除）
    def destroy
      # 设置删除时间戳
      @query.update!(deleted_at: Time.current)

      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 返回成功状态
      head :ok
    end

    private

    # 构建查询对象
    def build_query
      @query = Motor::Queries::Persistance.build_from_params(query_params)
    end

    # 允许的查询参数
    def query_params
      params.require(:data).permit(:name, :sql_body, :description, preferences: {}, tags: [])
    end
  end
end
