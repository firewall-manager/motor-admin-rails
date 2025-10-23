# frozen_string_literal: true

module Motor
  # 模式控制器，处理数据模式信息的获取
  class SchemaController < ApiBaseController
    # 跳过授权检查
    skip_authorization_check

    # 显示前授权资源访问
    before_action :authorize_resource, only: :show

    # 获取所有模式信息
    def index
      # 渲染完整的模式信息
      render json: { data: schema }
    end

    # 获取特定资源的模式信息
    def show
      # 查找指定资源的模式信息
      render json: { data: schema.find { |model| model[:name] == resource_class.name.underscore } }
    end

    private

    # 获取模式信息
    def schema
      # 构建并缓存模式信息
      @schema ||= Motor::BuildSchema.call(Configs::LoadFromCache.load_cache_keys, current_ability)
    end

    # 获取资源类
    def resource_class
      # 根据资源名称参数获取资源类
      @resource_class ||= Motor::BuildSchema::Utils.classify_slug(params[:resource])
    end

    # 授权资源访问
    def authorize_resource
      # 检查对资源类的读取权限
      authorize!(resource_class, :read)
    end
  end
end
