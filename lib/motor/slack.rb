# frozen_string_literal: true

module Motor
  # Slack 集成模块，处理 Slack 对话和用户管理
  module Slack
    # 项目限制数量
    ITEMS_LIMIT = 1000

    module_function

    # 获取所有对话（包括频道和用户）
    def conversations
      # 加载频道和用户，合并为对话列表
      Slack::Client.load_conversations(limit: ITEMS_LIMIT)['channels'] +
        Slack::Client.load_users(limit: ITEMS_LIMIT)['members']
    end
  end
end

require_relative './slack/client'
