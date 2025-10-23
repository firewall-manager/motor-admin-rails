# frozen_string_literal: true

module Motor
  # 提醒模型，处理用户提醒功能
  class Reminder < ::Motor::ApplicationRecord
    # 启用审计功能
    audited

    # 关联到记录（多态关联，可选）
    belongs_to :record, polymorphic: true, optional: true
    # 关联到作者（多态关联）
    belongs_to :author, polymorphic: true
    # 关联到接收者（多态关联）
    belongs_to :recipient, polymorphic: true

    # 关联到通知（一对多关系）
    has_many :notifications, as: :record, dependent: :destroy
  end
end
