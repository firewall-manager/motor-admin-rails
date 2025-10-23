# frozen_string_literal: true

module Motor
  # 笔记模块，处理笔记的标签、持久化、通知和提醒功能
  module Notes
  end
end

require_relative './notes/tags'
require_relative './notes/persist'
require_relative './notes/notify_mentions'
require_relative './notes/notify_reminder'
require_relative './notes/reminders_scheduler'
