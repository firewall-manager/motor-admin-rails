# frozen_string_literal: true

module Motor
  # 笔记标签关联模型，连接笔记和标签的多对多关系
  class NoteTagTag < ::Motor::ApplicationRecord
    # 关联到标签（使用 NoteTag 类）
    belongs_to :tag, class_name: 'Motor::NoteTag'
    # 关联到笔记
    belongs_to :note
  end
end
