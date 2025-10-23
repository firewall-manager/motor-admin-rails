# frozen_string_literal: true

module Motor
  # 警报锁模型，用于防止重复发送警报
  class AlertLock < ::Motor::ApplicationRecord
    # 关联到警报
    belongs_to :alert
  end
end
