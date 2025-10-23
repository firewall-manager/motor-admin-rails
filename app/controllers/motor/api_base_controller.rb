# frozen_string_literal: true

module Motor
  # API 控制器基类，提供 API 接口的基础功能
  class ApiBaseController < ActionController::API
    # 包含当前用户方法模块
    include Motor::CurrentUserMethod
    # 包含当前权限能力模块
    include Motor::CurrentAbility

    # 如果 ActionText 可用，设置内容渲染器
    if defined?(ActionText::Content)
      before_action do
        ActionText::Content.renderer = Motor::ApplicationController.renderer.new(request.env)
      end
    end

    # 非测试环境下设置异常处理
    unless Rails.env.test?
      # 处理标准异常，记录错误并返回 500 状态
      rescue_from StandardError do |e|
        Rails.logger.error(e)
        Rails.logger.error(e.backtrace.join("\n"))

        render json: { errors: [e.message] }, status: :internal_server_error
      end

      # 处理权限拒绝异常，返回相应的错误信息
      rescue_from CanCan::AccessDenied do |e|
        Rails.logger.error(e)

        # 根据操作类型返回不同的错误信息
        if params[:action].in?(%w[create update destroy])
          render json: { errors: [I18n.t('motor.not_authorized_to_perform_action')] }, status: :forbidden
        else
          render json: { errors: [e.message] }, status: :forbidden
        end
      end
    end
  end
end
