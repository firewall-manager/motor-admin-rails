# frozen_string_literal: true

module Motor
  # 配置模型，存储系统配置信息
  class Config < ::Motor::ApplicationRecord
    # 启用审计功能
    audited

    # 根据 Rails 版本选择序列化方式
    if Rails.version.to_f >= 7.1
      serialize :value, coder: HashSerializer
    else
      serialize :value, HashSerializer
    end
  end
end
