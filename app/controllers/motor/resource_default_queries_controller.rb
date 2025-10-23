# frozen_string_literal: true

module Motor
  # 资源默认查询控制器，获取资源的默认 SQL 查询
  class ResourceDefaultQueriesController < ApiBaseController
    # 跳过授权检查
    skip_authorization_check

    # 授权资源访问
    before_action :authorize_resource

    # 获取资源的默认查询 SQL
    def show
      # 渲染资源默认查询 SQL 的 JSON 响应
      render json: { data: { sql: resource_class.all.to_sql } }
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
