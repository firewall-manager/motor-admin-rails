# frozen_string_literal: true

module Motor
  # 资源控制器，处理数据资源的配置和管理
  class ResourcesController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权资源
    load_and_authorize_resource

    # 获取资源列表
    def index
      # 渲染资源的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@resources, params, current_ability) }
    end

    # 创建新资源
    def create
      # 持久化资源配置
      Motor::Resources::PersistConfigs.call(@resource)
      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染创建的资源 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@resource, params, current_ability) }
    end

    private

    # 允许的资源参数
    def resource_params
      params.require(:data).permit!
    end
  end
end
