# frozen_string_literal: true

module Motor
  module Notes
    # 提醒调度器模块
    # 负责定时检查和发送提醒通知
    module RemindersScheduler
      # 调度器执行间隔
      SCHEDULER_INTERVAL = 1.minute
      # 检查历史时长
      CHECK_BEHIND_DURATION = 6.hours

      # 调度器任务
      SCHEDULER_TASK = Concurrent::TimerTask.new(
        execution_interval: SCHEDULER_INTERVAL
      ) { Motor::Notes::RemindersScheduler.call }

      # 提醒通知关联SQL
      REMINDER_NOTIFICATIONS_JOIN_SQL = <<~SQL.squish
        LEFT JOIN motor_notifications
        ON cast(motor_notifications.record_id as int) = motor_reminders.id
        AND motor_notifications.record_type = 'Motor::Reminder'
      SQL

      module_function

      # 执行提醒检查
      # @return [void]
      def call
        ActiveRecord::Base.logger.silence do
          load_reminders.each do |reminder|
            ::Motor::NotifyReminderJob.perform_later(reminder)
          rescue StandardError => e
            Rails.logger.error(e)
          end
        end
      end

      # 加载需要发送的提醒
      # @return [ActiveRecord::Relation] 提醒记录集合
      def load_reminders
        ::Motor::Reminder
          .joins(REMINDER_NOTIFICATIONS_JOIN_SQL)
          .where(scheduled_at: CHECK_BEHIND_DURATION.ago..Time.current.end_of_minute)
          .where(motor_notifications: { id: nil })
      end
    end
  end
end
