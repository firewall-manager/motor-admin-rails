# frozen_string_literal: true

module Motor
  # 通知模型，处理用户通知信息
  class Notification < ::Motor::ApplicationRecord
    # 通知状态常量
    STATUSES = [
      PENDING = 'pending'  # 待处理状态
    ].freeze

    # 关联到记录（多态关联，可选）
    belongs_to :record, polymorphic: true, optional: true
    # 关联到接收者（多态关联）
    belongs_to :recipient, polymorphic: true

    # 设置状态属性，默认为待处理
    attribute :status, type: :string, default: PENDING
  end
end
