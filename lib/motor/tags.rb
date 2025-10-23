# frozen_string_literal: true

module Motor
  # 标签模块，处理标签的分配和管理
  module Tags
    module_function

    # 为可标记对象分配标签
    def assign_tags(taggable, tags)
      return taggable unless tags

      # 遍历所有标签名称
      tags.each do |tag_name|
        # 跳过已存在的标签
        next if taggable.taggable_tags.find { |tt| tt.tag.name.casecmp(tag_name).zero? }

        # 查找或创建标签
        tag = Tag.find_or_initialize_by(name: tag_name)

        # 创建标签关联
        taggable.taggable_tags.new(tag: tag)
      end

      # 如果对象已持久化，移除不存在的标签
      remove_missing_tags(taggable, tags) if taggable.persisted?

      taggable
    end

    # 移除不存在的标签
    def remove_missing_tags(taggable, tags)
      # 将标签名称转换为小写进行比较
      downcase_tags = tags.map(&:downcase)
      # 找出需要移除的标签
      tags_to_remove = taggable.tags.reject { |tt| tt.name.downcase.in?(downcase_tags) }

      # 移除标签
      taggable.tags -= tags_to_remove

      taggable
    end
  end
end
