# frozen_string_literal: true

module Motor
  # 审计控制器，处理审计日志的查看
  class AuditsController < ApiBaseController
    # 加载和授权审计资源
    load_and_authorize_resource :audit

    # 获取审计日志列表
    def index
      # 调用 API 查询服务获取审计日志
      audits = Motor::ApiQuery.call(@audits, params)

      # 渲染审计日志的 JSON 响应，包含数据和元数据
      render json: {
        data: Motor::ApiQuery::BuildJson.call(audits, params, current_ability),
        meta: Motor::ApiQuery::BuildMeta.call(audits, params)
      }
    end
  end
end
