# frozen_string_literal: true

module Motor
  # Slack 对话控制器，获取 Slack 对话列表
  class SlackConversationsController < ApiBaseController
    # 获取 Slack 对话列表
    def index
      # 授权创建警报的权限
      authorize!(:create, Motor::Alert)

      # 渲染 Slack 对话列表的 JSON 响应
      render json: { data: Motor::Slack.conversations }
    end
  end
end
