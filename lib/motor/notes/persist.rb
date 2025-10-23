# frozen_string_literal: true

module Motor
  module Notes
    # 笔记持久化模块
    # 负责处理笔记的保存和广播
    module Persist
      # 标签正则表达式
      TAG_REGEXP = /#\w+?\b/.freeze

      module_function

      # 保存笔记
      # @param note [Note] 笔记对象
      # @param current_user [User, nil] 当前用户
      # @return [Note] 保存后的笔记对象
      def call(note, current_user)
        note.author ||= current_user

        tags = parse_tag_names(note)

        Motor::Notes::Tags.assign_tags(note, tags)

        note.save!

        broadcast_note(note)

        note
      end

      # 广播笔记更新
      # @param note [Note] 笔记对象
      # @return [void]
      def broadcast_note(note)
        Motor::NotesChannel.broadcast_to(
          note.values_at(:record_type, :record_id).join(':'),
          ['update', note.as_json(include: %i[author tags reminders])]
        )
      end

      # 解析笔记中的标签名称
      # @param note [Note] 笔记对象
      # @return [Array] 标签名称数组
      def parse_tag_names(note)
        note.body.scan(TAG_REGEXP).pluck(1..)
      end
    end
  end
end
