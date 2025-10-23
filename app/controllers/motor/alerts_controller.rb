# frozen_string_literal: true

module Motor
  # 警报控制器，处理数据查询警报的配置和管理
  class AlertsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权警报资源，只对指定操作生效
    load_and_authorize_resource :alert, only: %i[index show update destroy]

    # 创建前构建警报对象
    before_action :build_alert, only: :create
    # 对创建操作进行授权
    authorize_resource :alert, only: :create

    # 获取警报列表
    def index
      # 渲染活跃警报的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@alerts.active, params, current_ability) }
    end

    # 显示单个警报
    def show
      # 渲染单个警报的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@alert, params, current_ability) }
    end

    # 创建新警报
    def create
      if Motor::Alerts::Persistance.name_already_exists?(@alert)
        # 如果名称已存在，返回错误响应
        name_already_exists_response
      else
        # 在事务中保存警报
        ApplicationRecord.transaction { @alert.save! }
        # 清除警报缓存
        Motor::Alerts::ScheduledAlertsCache.clear
        # 写入配置文件
        Motor::Configs::WriteToFile.call

        # 渲染创建的警报 JSON 响应
        render json: { data: Motor::ApiQuery::BuildJson.call(@alert, params, current_ability) }
      end
    rescue Motor::Alerts::Persistance::InvalidInterval
      # 处理无效间隔错误
      invalid_interval_response
    end

    # 更新警报
    def update
      # 从参数更新警报
      Motor::Alerts::Persistance.update_from_params!(@alert, alert_params)
      # 清除警报缓存
      Motor::Alerts::ScheduledAlertsCache.clear
      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染更新后的警报 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@alert, params, current_ability) }
    rescue Motor::Alerts::Persistance::NameAlreadyExists
      # 处理名称已存在错误
      name_already_exists_response
    rescue Motor::Alerts::Persistance::InvalidInterval
      # 处理无效间隔错误
      invalid_interval_response
    end

    # 删除警报（软删除）
    def destroy
      # 设置删除时间戳
      @alert.update!(deleted_at: Time.current)

      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 返回成功状态
      head :ok
    end

    private

    # 名称已存在错误响应
    def name_already_exists_response
      render json: { errors: [{ source: 'name', detail: 'Name already exists' }] },
             status: :unprocessable_entity
    end

    # 无效间隔错误响应
    def invalid_interval_response
      render json: { errors: [{ source: 'preferences.interval', detail: 'Invalid interval' }] },
             status: :unprocessable_entity
    end

    # 构建警报对象
    def build_alert
      @alert = Motor::Alerts::Persistance.build_from_params(alert_params)
    end

    # 允许的警报参数
    def alert_params
      params.require(:data).permit(
        :query_id,
        :name,
        :description,
        :to_emails,
        :is_enabled,
        preferences: {},
        tags: []
      )
    end
  end
end
