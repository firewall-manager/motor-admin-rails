# frozen_string_literal: true

module Motor
  # 通知通道，处理用户通知的实时推送
  class NotificationsChannel < ::Motor::ApplicationCable::Channel
    # 订阅时开始监听当前用户的通知
    def subscribed
      stream_for current_user if respond_to?(:current_user)
    end
  end
end
