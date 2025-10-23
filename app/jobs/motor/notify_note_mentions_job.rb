# frozen_string_literal: true

module Motor
  # 笔记提及通知任务，处理笔记中用户提及的通知
  class NotifyNoteMentionsJob < ApplicationJob
    # 执行笔记提及通知任务
    def perform(note, current_user)
      # 调用笔记提及通知服务
      Motor::Notes::NotifyMentions.call(note, current_user)
    end
  end
end
