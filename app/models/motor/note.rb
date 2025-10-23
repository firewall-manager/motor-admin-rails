# frozen_string_literal: true

module Motor
  # 笔记模型，用于存储用户创建的笔记内容
  class Note < ::Motor::ApplicationRecord
    # 启用审计功能，记录变更历史
    audited

    # 关联到作者（多态关联，可选）
    belongs_to :author, polymorphic: true, optional: true
    # 关联到记录（多态关联）
    belongs_to :record, polymorphic: true

    # 关联到笔记标签中间表
    has_many :note_tag_tags, dependent: :destroy
    # 通过中间表关联到标签
    has_many :tags, through: :note_tag_tags, class_name: 'Motor::NoteTag'

    # 关联到提醒（多态关联）
    has_many :reminders, as: :record, dependent: :destroy
    # 关联到通知（多态关联）
    has_many :notifications, as: :record, dependent: :destroy

    # 作用域：只返回未删除的笔记
    scope :active, -> { where(deleted_at: nil) }
  end
end
