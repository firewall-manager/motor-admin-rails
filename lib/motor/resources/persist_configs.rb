# frozen_string_literal: true

module Motor
  module Resources
    # 持久化配置模块
    # 负责保存资源配置到数据库，处理配置的标准化和持久化
    # 支持列、操作、标签页、作用域、关联等配置的保存
    module PersistConfigs
      # 列配置默认值
      COLUMN_DEFAULTS = BuildSchema::COLUMN_DEFAULTS
      # 操作配置默认值
      ACTION_DEFAULTS = BuildSchema::ACTION_DEFAULTS
      # 标签页配置默认值
      TAB_DEFAULTS = BuildSchema::TAB_DEFAULTS
      # 作用域配置默认值
      SCOPE_DEFAULTS = BuildSchema::SCOPE_DEFAULTS
      # 关联配置默认值
      ASSOCIATION_DEFAULTS = BuildSchema::ASSOCIATION_DEFAULTS

      module_function

      # 持久化资源配置
      # 将资源配置保存到数据库，处理重复键冲突
      # @param resource [Motor::Resource] 资源对象
      # @return [Motor::Resource] 保存后的资源对象
      def call(resource)
        # 获取资源配置
        preferences = resource.preferences

        # 查找或初始化资源记录
        resource = Motor::Resource.find_or_initialize_by(name: resource.name)

        # 分配并标准化配置
        assign_preferences!(resource, preferences)

        # 保存资源
        resource.save!

        resource
      rescue ActiveRecord::RecordNotUnique
        # 处理重复键冲突，重试
        retry
      end

      # 分配资源配置
      # 将配置标准化并分配给资源对象
      # @param resource [Motor::Resource] 资源对象
      # @param preferences [HashWithIndifferentAccess] 配置哈希
      # @return [Motor::Resource] 资源对象
      def assign_preferences!(resource, preferences)
        # 获取默认模式
        default_schema = fetch_default_schema(resource.name)

        # 标准化配置并分配给资源
        resource.preferences = normalize_preferences(
          default_schema,
          resource.preferences,
          preferences
        )

        resource
      end

      # 标准化配置
      # 合并默认、现有和新配置，移除默认值
      # @param default_prefs [HashWithIndifferentAccess] 默认配置
      # @param existing_prefs [HashWithIndifferentAccess] 现有配置
      # @param new_prefs [HashWithIndifferentAccess] 新配置
      # @return [HashWithIndifferentAccess] 标准化后的配置
      def normalize_preferences(default_prefs, existing_prefs, new_prefs)
        # 提取资源属性
        normalized_preferences = new_prefs.slice(*RESOURCE_ATTRS).with_indifferent_access
        # 合并现有配置
        normalized_preferences = existing_prefs.merge(normalized_preferences)
        # 移除默认值
        normalized_preferences = reject_default(default_prefs, normalized_preferences)

        # 标准化各种配置类型
        normalize_configs!(normalized_preferences, :columns, default_prefs, existing_prefs, new_prefs)
        normalize_configs!(normalized_preferences, :associations, default_prefs, existing_prefs, new_prefs)
        normalize_configs!(normalized_preferences, :actions, default_prefs, existing_prefs, new_prefs)
        normalize_configs!(normalized_preferences, :tabs, default_prefs, existing_prefs, new_prefs)
        normalize_configs!(normalized_preferences, :scopes, default_prefs, existing_prefs, new_prefs)

        normalized_preferences.compact
      end

      # 标准化配置项
      # 调用对应的标准化方法处理特定类型的配置
      # @param preferences [Hash] 配置哈希
      # @param configs_name [Symbol] 配置类型名称
      # @param default_prefs [Hash] 默认配置
      # @param existing_prefs [Hash] 现有配置
      # @param new_prefs [Hash] 新配置
      # @return [Hash] 更新后的配置
      def normalize_configs!(preferences, configs_name, default_prefs, existing_prefs, new_prefs)
        return preferences if new_prefs[configs_name].blank?

        # 调用对应的标准化方法
        normalized_configs = public_send("normalize_#{configs_name}",
                                         default_prefs[configs_name],
                                         existing_prefs.fetch(configs_name, []),
                                         new_prefs.fetch(configs_name, []))

        # 更新配置
        preferences[configs_name] = normalized_configs

        preferences
      end

      # 标准化列配置
      # 合并默认、现有和新列配置，移除默认值
      # @param default_columns [Array<HashWithIndifferentAccess>] 默认列配置
      # @param existing_columns [Array<HashWithIndifferentAccess>] 现有列配置
      # @param new_columns [Array<HashWithIndifferentAccess>] 新列配置
      # @return [Array<HashWithIndifferentAccess>] 标准化后的列配置
      def normalize_columns(default_columns, existing_columns, new_columns)
        # 获取需要更新的列名
        fetch_update_names(existing_columns, new_columns).uniq.map do |name|
          new_column = safe_fetch_by_name(new_columns, name)

          # 跳过标记为删除的列
          next if new_column[:_remove]

          # 获取现有和默认列配置
          existing_column = safe_fetch_by_name(existing_columns, name)
          default_column = safe_fetch_by_name(default_columns, name)
          column_attrs = new_column.slice(*COLUMN_ATTRS)

          # 合并配置并移除默认值
          normalized_column = existing_column.merge(column_attrs)
          normalized_column = reject_default(default_column, normalized_column)

          next if normalized_column.blank?

          # 设置列名
          normalized_column[:name] ||= name

          normalized_column
        end.compact.presence
      end

      # @param default_actions [Array<HashWithIndifferentAccess>]
      # @param existing_actions [Array<HashWithIndifferentAccess>]
      # @param new_actions [Array<HashWithIndifferentAccess>]
      # @return [Array<HashWithIndifferentAccess>]
      def normalize_actions(default_actions, existing_actions, new_actions)
        fetch_update_names(existing_actions, new_actions).map do |name|
          new_action = safe_fetch_by_name(new_actions, name)

          next if new_action[:_remove]

          existing_action = safe_fetch_by_name(existing_actions, name)
          default_action = safe_fetch_by_name(default_actions, name)
          action_attrs = new_action.slice(*ACTION_ATTRS)

          normalized_action = existing_action.merge(action_attrs)
          normalized_action = reject_default(default_action.presence || ACTION_DEFAULTS, normalized_action)

          next if normalized_action.blank?

          normalized_action[:name] ||= name

          normalized_action
        end.compact.presence
      end

      # @param default_tabs [Array<HashWithIndifferentAccess>]
      # @param existing_tabs [Array<HashWithIndifferentAccess>]
      # @param new_tabs [Array<HashWithIndifferentAccess>]
      # @return [Array<HashWithIndifferentAccess>]
      def normalize_tabs(default_tabs, existing_tabs, new_tabs)
        fetch_update_names(existing_tabs, new_tabs).uniq.map do |name|
          new_tab = safe_fetch_by_name(new_tabs, name)

          next if new_tab[:_remove]

          existing_tab = safe_fetch_by_name(existing_tabs, name)
          default_tab = safe_fetch_by_name(default_tabs, name)
          tab_attrs = new_tab.slice(*TAB_ATTRS)

          normalized_tab = existing_tab.merge(tab_attrs)
          normalized_tab = reject_default(default_tab.presence || TAB_DEFAULTS, normalized_tab)

          next if normalized_tab.blank?

          normalized_tab[:name] ||= name

          normalized_tab
        end.compact.presence
      end

      # @param default_scopes [Array<HashWithIndifferentAccess>]
      # @param existing_scopes [Array<HashWithIndifferentAccess>]
      # @param new_scopes [Array<HashWithIndifferentAccess>]
      # @return [Array<HashWithIndifferentAccess>]
      def normalize_scopes(default_scopes, existing_scopes, new_scopes)
        fetch_update_names(existing_scopes, new_scopes).uniq.map do |name|
          new_scope = safe_fetch_by_name(new_scopes, name)

          next if new_scope[:_remove]

          existing_scope = safe_fetch_by_name(existing_scopes, name)
          default_scope = safe_fetch_by_name(default_scopes, name)
          scope_attrs = new_scope.slice(*SCOPE_ATTRS)

          normalized_scope = existing_scope.merge(scope_attrs)
          normalized_scope = reject_default(default_scope.presence || SCOPE_DEFAULTS, normalized_scope)

          next if normalized_scope.blank?

          normalized_scope[:name] ||= name

          normalized_scope
        end.compact.presence
      end

      # @param default_assocs [Array<HashWithIndifferentAccess>]
      # @param existing_assocs [Array<HashWithIndifferentAccess>]
      # @param new_assocs [Array<HashWithIndifferentAccess>]
      # @return [Array<HashWithIndifferentAccess>]
      def normalize_associations(default_assocs, existing_assocs, new_assocs)
        (existing_assocs.pluck(:name) + new_assocs.pluck(:name)).uniq.map do |name|
          new_assoc = safe_fetch_by_name(new_assocs, name)

          next if new_assoc[:_remove]

          existing_assoc = safe_fetch_by_name(existing_assocs, name)
          default_assoc = safe_fetch_by_name(default_assocs, name)
          assoc_attrs = new_assoc.slice(*ASSOCIATION_ATTRS)

          normalized_assoc = existing_assoc.merge(assoc_attrs)
          normalized_assoc = reject_default(default_assoc.presence || ASSOCIATION_DEFAULTS, normalized_assoc)

          normalized_assoc.merge(name: name) if normalized_assoc.present?
        end.compact.presence
      end

      # 获取需要更新的名称列表
      # 合并现有项目名称和新项目名称
      # @param existing_items [Array] 现有项目列表
      # @param new_items [Array] 新项目列表
      # @return [Array] 唯一名称列表
      def fetch_update_names(existing_items, new_items)
        new_names = new_items.map { |e| e[:_update] || e[:name] }

        (existing_items.pluck(:name) + new_names).uniq
      end

      # 安全获取项目
      # 根据名称或更新标识查找项目
      # @param list [Array] 项目列表
      # @param name [String] 项目名称
      # @return [Hash] 找到的项目或空哈希
      def safe_fetch_by_name(list, name)
        list.find { |e| e[:_update] == name || e[:name] == name } || {}
      end

      # 获取默认模式
      # 从Rails模型构建默认配置模式
      # @param resource_name [String] 资源名称
      # @return [HashWithIndifferentAccess] 默认配置模式
      def fetch_default_schema(resource_name)
        # 获取模型类
        model = resource_name.classify.constantize

        # 构建模型模式并添加自定义SQL
        BuildSchema::LoadFromRails.build_model_schema(model).merge(custom_sql: model.all.to_sql)
      end

      # 移除默认值
      # 比较配置与默认值，移除相同的值
      # @param default [HashWithIndifferentAccess] 默认配置
      # @param new [HashWithIndifferentAccess] 新配置
      # @return [HashWithIndifferentAccess] 移除默认值后的配置
      def reject_default(default, new)
        return new unless default

        # 移除与默认值相同的配置项
        new.reject do |key, value|
          default[key].to_json ==
            if value.is_a?(Hash) || value.is_a?(ActiveSupport::HashWithIndifferentAccess)
              value.select { |_, v| v.present? }.to_json
            else
              value.to_json
            end
        end
      end
    end
  end
end
