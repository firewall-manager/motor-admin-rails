# frozen_string_literal: true

module Motor
  module BuildSchema
    # 默认配置模块，提供架构的默认操作和标签页配置
    module Defaults
      module_function

      # 默认操作配置
      # 提供标准的 CRUD 操作配置（创建、编辑、删除）
      # @return [Array<Hash>] 操作配置数组
      # rubocop:disable Metrics/MethodLength
      def actions
        [
          {
            name: 'create',                              # 操作名称
            display_name: I18n.t('motor.create'),       # 显示名称
            action_type: BuildSchema::DEFAULT_TYPE,     # 操作类型
            preferences: {},                           # 用户偏好设置
            apply_on: 'collection',                     # 应用于集合（批量操作）
            visible: true                               # 是否可见
          },
          {
            name: 'edit',                               # 操作名称
            display_name: I18n.t('motor.edit'),        # 显示名称
            action_type: BuildSchema::DEFAULT_TYPE,    # 操作类型
            preferences: {},                           # 用户偏好设置
            apply_on: 'member',                        # 应用于单个成员
            visible: true                              # 是否可见
          },
          {
            name: 'remove',                             # 操作名称
            display_name: I18n.t('motor.remove'),     # 显示名称
            action_type: BuildSchema::DEFAULT_TYPE,   # 操作类型
            preferences: {},                          # 用户偏好设置
            apply_on: 'member',                       # 应用于单个成员
            visible: true                             # 是否可见
          }
        ].freeze
      end

      # 默认标签页配置
      # 提供标准的详情、审计和笔记标签页配置
      # @return [Array<Hash>] 标签页配置数组
      def tabs
        [
          {
            name: 'details',                           # 标签页名称
            display_name: I18n.t('motor.details'),    # 显示名称
            tab_type: BuildSchema::DEFAULT_TYPE,       # 标签页类型
            preferences: {},                          # 用户偏好设置
            visible: true                             # 是否可见
          },
          {
            name: 'audits',                            # 标签页名称
            display_name: I18n.t('motor.audits'),     # 显示名称
            tab_type: BuildSchema::DEFAULT_TYPE,      # 标签页类型
            preferences: {},                         # 用户偏好设置
            visible: true                            # 是否可见
          },
          {
            name: 'notes',                            # 标签页名称
            display_name: I18n.t('motor.notes'),     # 显示名称
            tab_type: BuildSchema::DEFAULT_TYPE,     # 标签页类型
            preferences: {},                        # 用户偏好设置
            visible: true                           # 是否可见
          }
        ].freeze
      end
      # rubocop:enable Metrics/MethodLength
    end
  end
end
