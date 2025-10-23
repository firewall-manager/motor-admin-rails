# frozen_string_literal: true

module Motor
  # 标签模型，用于通用标签管理
  class Tag < ::Motor::ApplicationRecord
    # 关联到可标记标签关联表
    has_many :taggable_tags, dependent: :destroy
  end
end
