# frozen_string_literal: true

module Motor
  # 可标记标签关联模型，实现多态标签功能
  class TaggableTag < ::Motor::ApplicationRecord
    # 关联到标签
    belongs_to :tag
    # 关联到可标记对象（多态关联）
    belongs_to :taggable, polymorphic: true
  end
end
