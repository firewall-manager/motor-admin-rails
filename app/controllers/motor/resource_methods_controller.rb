# frozen_string_literal: true

module Motor
  # 资源方法控制器，获取资源类的方法信息
  class ResourceMethodsController < ApiBaseController
    # 跳过授权检查
    skip_authorization_check

    # 授权资源访问
    before_action :authorize_resource

    # 获取资源类的方法信息
    def show
      # 渲染资源方法信息的 JSON 响应
      render json: { data: ActiveRecordUtils::FetchMethods.call(resource_class) }
    end

    private

    # 获取资源类
    def resource_class
      # 根据资源名称参数获取资源类
      @resource_class ||= Motor::BuildSchema::Utils.classify_slug(params[:resource])
    end

    # 授权资源访问
    def authorize_resource
      # 检查对资源类的管理权限
      authorize!(resource_class, :manage)
    end
  end
end
