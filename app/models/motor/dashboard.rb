# frozen_string_literal: true

module Motor
  # 仪表板模型，用于存储可视化仪表板配置
  class Dashboard < ::Motor::ApplicationRecord
    # 启用审计功能，记录变更历史
    audited

    # 关联到作者（多态关联，可选）
    belongs_to :author, polymorphic: true, optional: true

    # 关联到可标记标签中间表（多态关联）
    has_many :taggable_tags, as: :taggable, dependent: :destroy
    # 通过中间表关联到标签
    has_many :tags, through: :taggable_tags, class_name: 'Motor::Tag'

    # 设置偏好设置属性的默认值
    attribute :preferences, default: -> { ActiveSupport::HashWithIndifferentAccess.new }

    # 根据 Rails 版本选择序列化方式
    if Rails.version.to_f >= 7.1
      serialize :preferences, coder: HashSerializer
    else
      serialize :preferences, HashSerializer
    end

    # 作用域：只返回未删除的仪表板
    scope :active, -> { where(deleted_at: nil) }

    # 获取仪表板关联的查询
    def queries
      # 从布局配置中获取查询 ID，然后查找对应的查询
      Motor::Query.where(id: preferences[:layout].pluck(:query_id))
    end
  end
end
