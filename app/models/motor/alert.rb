# frozen_string_literal: true

module Motor
  # 警报模型，用于配置和管理数据查询警报
  class Alert < ::Motor::ApplicationRecord
    # 启用审计功能，记录变更历史
    audited

    # 关联到查询
    belongs_to :query
    # 关联到作者（多态关联，可选）
    belongs_to :author, polymorphic: true, optional: true

    # 关联到警报锁，防止重复执行
    has_many :alert_locks, dependent: :destroy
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

    # 作用域：只返回未删除的警报
    scope :active, -> { where(deleted_at: nil) }
    # 作用域：只返回启用的警报
    scope :enabled, -> { where(is_enabled: true) }

    # 解析 cron 表达式，用于定时执行
    def cron
      @cron ||=
        Fugit::Nat.parse("#{preferences[:interval]} #{ActiveSupport::TimeZone::MAPPING[preferences[:timezone]]}")
    end
  end
end
