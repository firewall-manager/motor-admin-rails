# frozen_string_literal: true

module Motor
  # API 配置控制器，处理外部 API 连接的配置管理
  class ApiConfigsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 创建前查找或初始化 API 配置
    before_action :find_or_initialize_api_config, only: :create
    # 加载和授权 API 配置资源
    load_and_authorize_resource

    # 获取 API 配置列表
    def index
      # 渲染活跃的 API 配置，按 ID 排序
      render json: { data: Motor::ApiQuery::BuildJson.call(@api_configs.active.order(:id), params, current_ability) }
    end

    # 创建或更新 API 配置
    def create
      # 保存 API 配置
      @api_config.save!

      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染创建的 API 配置 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@api_config, params, current_ability) }
    rescue ActiveRecord::RecordNotUnique
      # 如果记录不唯一，重新查找或初始化配置
      find_or_initialize_api_config

      # 重试操作
      retry
    end

    # 删除 API 配置（软删除）
    def destroy
      # 设置删除时间戳
      @api_config&.update!(deleted_at: Time.current)

      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 返回成功状态
      head :ok
    end

    private

    # 查找或初始化 API 配置
    def find_or_initialize_api_config
      # 从参数中提取配置信息
      name, url, description, preferences, credentials =
        api_config_params.values_at(:name, :url, :description, :preferences, :credentials)

      # 查找或创建 API 配置
      @api_config =
        Motor::ApiConfig.find_or_initialize_by(name: name).tap do |config|
          # 移除 URL 末尾的斜杠
          config.url = url.delete_suffix('/')
          config.description = description
          # 合并偏好设置
          config.preferences.merge!(preferences)
          # 合并凭据信息
          config.credentials.merge!(credentials)
          # 清除删除标记
          config.deleted_at = nil
        end
    end

    # 允许的 API 配置参数
    def api_config_params
      params.require(:data).permit(:name, :url, :description, preferences: {}, credentials: {})
    end
  end
end
