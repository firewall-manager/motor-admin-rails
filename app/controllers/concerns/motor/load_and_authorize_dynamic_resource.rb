# frozen_string_literal: true

module Motor
  # 动态资源加载和授权模块，处理动态资源的权限控制
  module LoadAndAuthorizeDynamicResource
    extend ActiveSupport::Concern

    # 互斥锁，确保线程安全
    MUTEX = Mutex.new

    # 资源实例变量名
    INSTANCE_VARIABLE_NAME = 'resource'
    # 关联资源实例变量名
    ASSOCIATION_INSTANCE_VARIABLE_NAME = 'associated_resource'

    included do
      # 在控制器动作执行前加载和授权资源
      before_action :load_and_authorize_resource
      # 在控制器动作执行前加载和授权关联
      before_action :load_and_authorize_association
    end

    # 获取资源类，支持缓存和线程安全
    def resource_class
      @resource_class ||= MUTEX.synchronize do
        Motor::Resources::FetchConfiguredModel.call(
          Motor::BuildSchema::Utils.classify_slug(resource_name_prefix + params[:resource]),
          cache_key: Motor::Resource.maximum(:updated_at)
        )
      end
    end

    # 资源名称前缀，子类可以重写
    def resource_name_prefix
      ''
    end

    # 加载和授权资源
    def load_and_authorize_resource
      # 构建资源选项
      options = {
        class: resource_class,
        parent: params[:association].present?,
        instance_name: INSTANCE_VARIABLE_NAME
      }

      # 如果有资源 ID，设置为父资源
      if params[:resource_id].present?
        options = options.merge(
          parent: true,
          id_param: :resource_id
        )
      end

      # 使用 CanCan 加载和授权资源
      CanCan::ControllerResource.new(
        self,
        options
      ).load_and_authorize_resource
    rescue ActiveRecord::RecordNotFound
      # 资源未找到时返回 404
      head :not_found
    end

    # 加载和授权关联资源
    def load_and_authorize_association
      return if params[:association].blank?

      # 获取关联定义
      association = resource_class.reflections[params[:association]]

      if association
        # 使用 CanCan 加载和授权关联资源
        CanCan::ControllerResource.new(
          self,
          class: association.klass,
          parent: false,
          through: :resource,
          through_association: params[:association].to_sym,
          instance_name: params[:action] == 'create' ? ASSOCIATION_INSTANCE_VARIABLE_NAME : INSTANCE_VARIABLE_NAME
        ).load_and_authorize_resource
      else
        # 关联不存在时返回错误
        render json: { message: 'Unknown association' }, status: :not_found
      end
    rescue ActiveRecord::RecordNotFound
      # 关联资源未找到时返回 404
      head :not_found
    end
  end
end
