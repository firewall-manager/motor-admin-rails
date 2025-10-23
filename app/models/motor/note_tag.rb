# frozen_string_literal: true

module Motor
  # 笔记标签模型，用于管理笔记的标签分类
  class NoteTag < ::Motor::ApplicationRecord
    # 关联到笔记标签关联表
    has_many :note_tag_tags, dependent: :destroy
  end
end
