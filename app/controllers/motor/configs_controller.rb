# frozen_string_literal: true

module Motor
  # 配置控制器，处理系统配置的管理
  class ConfigsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权配置资源
    load_and_authorize_resource

    # 获取配置列表
    def index
      # 渲染配置的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@configs, params, current_ability) }
    end

    # 创建或更新配置
    def create
      # 查找或创建配置项
      @config =
        Motor::Config.find_or_initialize_by(key: @config.key).tap do |config|
          # 设置配置值
          config.value = @config.value
        end

      # 保存配置
      @config.save!
      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染创建的配置 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@config, params, current_ability) }
    rescue ActiveRecord::RecordNotUnique
      # 如果记录不唯一，重试
      retry
    end

    private

    # 允许的配置参数
    def config_params
      params.require(:data).permit!
    end
  end
end
