# frozen_string_literal: true

module Motor
  # 资源模型，用于存储数据资源配置
  class Resource < ::Motor::ApplicationRecord
    # 启用审计功能，记录变更历史
    audited

    # 设置偏好设置属性的默认值
    attribute :preferences, default: -> { ActiveSupport::HashWithIndifferentAccess.new }

    # 根据 Rails 版本选择序列化方式
    if Rails.version.to_f >= 7.1
      serialize :preferences, coder: HashSerializer
    else
      serialize :preferences, HashSerializer
    end
  end
end
