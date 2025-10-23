# frozen_string_literal: true

module Motor
  module Alerts
    # 警报调度器模块，负责定时执行警报任务
    module Scheduler
      # 调度器执行间隔（1分钟）
      SCHEDULER_INTERVAL = 1.minute
      # 检查滞后时间（15分钟）
      CHECK_BEHIND_DURATION = 15.minutes

      # 调度器任务（定时执行）
      SCHEDULER_TASK = Concurrent::TimerTask.new(
        execution_interval: SCHEDULER_INTERVAL
      ) { Motor::Alerts::Scheduler.call }

      # 已处理警报缓存（防止重复执行）
      ALREADY_PROCESSED_CACHE = ActiveSupport::Cache::MemoryStore.new(size: 5.megabytes)

      module_function

      # 执行警报调度
      def call
        # 遍历所有缓存的警报
        ScheduledAlertsCache.all.each do |alert|
          # 检查警报是否应该在当前时间范围内执行
          next unless (CHECK_BEHIND_DURATION.ago..Time.current).cover?(alert.cron.previous_time.to_local_time)

          # 使用缓存防止重复执行
          ALREADY_PROCESSED_CACHE.fetch("#{alert.id}-#{alert.cron.previous_time.to_i}") do
            # 异步执行警报发送任务
            Motor::AlertSendingJob.perform_later(alert).job_id
          end
        rescue StandardError => e
          # 记录错误但不中断其他警报的执行
          Rails.logger.error(e)
        end
      end
    end
  end
end
