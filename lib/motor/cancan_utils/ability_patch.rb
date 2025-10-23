# frozen_string_literal: true

module Motor
  module CancanUtils
    # CanCan 能力补丁模块，扩展 CanCan::Ability 的功能
    # 提供规则序列化、哈希计算和别名操作等功能
    module AbilityPatch
      # 序列化权限规则
      # 将 CanCan 权限规则转换为可序列化的哈希格式
      # @return [Array<Hash>] 序列化后的规则数组
      def serialized_rules
        return [] unless @rules

        @rules.map do |rule|
          {
            base_behavior: rule.base_behavior,        # 基础行为（允许/拒绝）
            actions: expand_actions(rule.actions),     # 展开的操作列表
            subjects: rule.subjects.map(&:to_s),     # 主体对象（转换为字符串）
            attributes: rule.attributes,              # 属性限制
            conditions: rule.conditions.as_json       # 条件（转换为 JSON）
          }
        end
      end

      # 计算规则哈希值
      # 用于缓存和比较权限规则是否发生变化
      # @return [Integer] 规则哈希值
      def rules_hash
        serialized_rules.hash
      end

      private

      # 默认别名操作
      # 定义操作的别名映射，用于统一操作名称
      # @return [Hash] 别名操作映射
      def default_alias_actions
        super.merge(destroy: %i[remove delete])  # 将 destroy 操作映射到 remove 和 delete
      end
    end
  end
end
