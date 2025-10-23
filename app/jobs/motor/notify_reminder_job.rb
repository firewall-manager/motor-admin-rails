# frozen_string_literal: true

module Motor
  # 提醒通知任务，处理定时提醒的通知发送
  class NotifyReminderJob < ApplicationJob
    # 执行提醒通知任务
    def perform(reminder)
      # 调用提醒通知服务
      Motor::Notes::NotifyReminder.call(reminder)
    end
  end
end
