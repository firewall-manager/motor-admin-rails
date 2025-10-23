# frozen_string_literal: true

module Motor
  # 警报发送任务，处理数据查询警报的发送
  class AlertSendingJob < ApplicationJob
    # 执行警报发送任务
    def perform(alert)
      # 创建警报锁，防止重复发送
      Motor::AlertLock.create!(alert_id: alert.id, lock_timestamp: alert.cron.previous_time.to_i)

      # 发送警报
      Motor::Alerts.send_alert(alert)
    rescue ActiveRecord::RecordNotUnique
      # 如果记录不唯一（重复发送），忽略错误
      nil
    end
  end
end
