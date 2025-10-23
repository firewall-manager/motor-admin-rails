# frozen_string_literal: true

module Motor
  # 通知控制器，处理用户通知的管理
  class NotificationsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权通知资源
    load_and_authorize_resource :notification

    # 获取通知列表
    def index
      # 获取当前用户的通知，按创建时间倒序排列
      @notifications =
        Motor::ApiQuery.call(@notifications.where(recipient: current_user).order(created_at: :desc), params)

      # 渲染通知列表的 JSON 响应，包含元数据
      render json: {
        data: Motor::ApiQuery::BuildJson.call(@notifications, params, current_ability),
        meta: Motor::ApiQuery::BuildMeta.call(@notifications, params)
      }
    end

    # 更新通知状态
    def update
      # 更新通知参数
      @notification.update!(notification_params)

      # 通过 WebSocket 广播通知更新
      Motor::NotificationsChannel.broadcast_to(current_user, ['update', @notification.as_json(include: %i[record])])

      # 渲染更新后的通知 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@notification, params, current_ability) }
    end

    private

    # 允许的通知参数
    def notification_params
      params.require(:data).permit(:status)
    end
  end
end
