# frozen_string_literal: true

module Motor
  # 仪表板控制器，处理可视化仪表板的配置和管理
  class DashboardsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权仪表板资源，只对指定操作生效
    load_and_authorize_resource :dashboard, only: %i[index show update destroy]

    # 创建前构建仪表板对象
    before_action :build_dashboard, only: :create
    # 对创建操作进行授权
    authorize_resource :dashboard, only: :create

    # 获取仪表板列表
    def index
      # 渲染活跃仪表板的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@dashboards.active, params, current_ability) }
    end

    # 显示单个仪表板
    def show
      # 渲染单个仪表板的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@dashboard, params, current_ability) }
    end

    # 创建新仪表板
    def create
      if Motor::Dashboards::Persistance.title_already_exists?(@dashboard)
        # 如果标题已存在，返回错误响应
        render json: { errors: [{ source: 'title', detail: 'Title already exists' }] }, status: :unprocessable_entity
      else
        # 在事务中保存仪表板
        ApplicationRecord.transaction { @dashboard.save! }
        # 写入配置文件
        Motor::Configs::WriteToFile.call

        # 渲染创建的仪表板 JSON 响应
        render json: { data: Motor::ApiQuery::BuildJson.call(@dashboard, params, current_ability) }
      end
    rescue ActiveRecord::RecordNotUnique
      # 如果记录不唯一，重试
      retry
    end

    # 更新仪表板
    def update
      # 从参数更新仪表板
      Motor::Dashboards::Persistance.update_from_params!(@dashboard, dashboard_params)
      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染更新后的仪表板 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@dashboard, params, current_ability) }
    rescue Motor::Dashboards::Persistance::TitleAlreadyExists
      # 处理标题已存在错误
      render json: { errors: [{ source: 'title', detail: 'Title already exists' }] }, status: :unprocessable_entity
    end

    # 删除仪表板（软删除）
    def destroy
      # 设置删除时间戳
      @dashboard.update!(deleted_at: Time.current)

      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 返回成功状态
      head :ok
    end

    private

    # 构建仪表板对象
    def build_dashboard
      @dashboard = Motor::Dashboards::Persistance.build_from_params(dashboard_params)

      # 为仪表板定义标签方法
      @dashboard.define_singleton_method(:tags) do
        taggable_tags.map(&:tag)
      end
    end

    # 允许的仪表板参数
    def dashboard_params
      params.require(:data).permit(:title, :description, preferences: {}, tags: [])
    end
  end
end
