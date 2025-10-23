# frozen_string_literal: true

module Motor
  module BuildSchema
    # 合并架构配置模块，将用户配置与默认架构合并
    module MergeSchemaConfigs
      module_function

      # 合并架构配置
      # 将用户自定义配置与默认架构配置合并
      # @param schema [Array<HashWithIndifferentAccess>] 默认架构配置数组
      # @param cache_keys [Hash] 缓存键哈希
      # @return [Array<HashWithIndifferentAccess>] 合并后的架构配置数组
      def call(schema, cache_keys = {})
        # 加载用户配置
        configs = load_configs(cache_keys)

        # 为每个模型合并配置
        schema.map do |model|
          merge_model(model, configs.fetch(model[:name], {}))
        end
      end

      # 合并模型配置
      # 将用户配置与默认模型架构合并
      # @param model [HashWithIndifferentAccess] 默认模型架构
      # @param configs [HashWithIndifferentAccess] 用户配置
      # @return [HashWithIndifferentAccess] 合并后的模型架构
      def merge_model(model, configs)
        # 合并资源属性（基本信息）
        updated_model = model.merge(configs.slice(*Resources::RESOURCE_ATTRS))

        # 合并各个组件（操作、关联、列、标签页、作用域）
        merge_actions!(updated_model, configs)
        merge_associations!(updated_model, configs)
        merge_columns!(updated_model, configs)
        merge_tabs!(updated_model, configs)
        merge_scopes!(updated_model, configs)

        updated_model
      end

      # 合并关联配置
      # @param model [HashWithIndifferentAccess] 模型架构
      # @param configs [HashWithIndifferentAccess] 用户配置
      # @return [HashWithIndifferentAccess] 更新后的模型架构
      def merge_associations!(model, configs)
        # 按名称合并关联，排除虚拟关联
        model[:associations] = merge_by_name(
          model[:associations],
          configs[:associations],
          ASSOCIATION_DEFAULTS,
          ->(scope) { !scope[:virtual] }
        )

        model
      end

      # 合并列配置
      # @param model [HashWithIndifferentAccess] 模型架构
      # @param configs [HashWithIndifferentAccess] 用户配置
      # @return [HashWithIndifferentAccess] 更新后的模型架构
      def merge_columns!(model, configs)
        # 先合并自定义 SQL 列，然后按名称合并列配置
        model[:columns] = merge_by_name(
          merge_custom_sql_columns(model[:columns], configs[:custom_sql]),
          configs[:columns],
          COLUMN_DEFAULTS,
          ->(scope) { !scope[:virtual] }
        )

        model
      end

      # 合并操作配置
      # @param model [HashWithIndifferentAccess] 模型架构
      # @param configs [HashWithIndifferentAccess] 用户配置
      # @return [HashWithIndifferentAccess] 更新后的模型架构
      def merge_actions!(model, configs)
        # 按名称合并操作配置
        model[:actions] = merge_by_name(
          model[:actions],
          configs[:actions],
          ACTION_DEFAULTS
        )

        model
      end

      # 合并标签页配置
      # @param model [HashWithIndifferentAccess] 模型架构
      # @param configs [HashWithIndifferentAccess] 用户配置
      # @return [HashWithIndifferentAccess] 更新后的模型架构
      def merge_tabs!(model, configs)
        # 按名称合并标签页配置
        model[:tabs] = merge_by_name(
          model[:tabs],
          configs[:tabs],
          TAB_DEFAULTS
        )

        model
      end

      # 合并作用域配置
      # @param model [HashWithIndifferentAccess] 模型架构
      # @param configs [HashWithIndifferentAccess] 用户配置
      # @return [HashWithIndifferentAccess] 更新后的模型架构
      def merge_scopes!(model, configs)
        # 按名称合并作用域配置，排除过滤类型作用域
        model[:scopes] = merge_by_name(
          model[:scopes],
          configs[:scopes],
          SCOPE_DEFAULTS,
          ->(scope) { scope[:scope_type] != 'filter' }
        )

        model
      end

      # 按名称合并配置项
      # @param defaults [Array<HashWithIndifferentAccess>] 默认配置项
      # @param configs [Array<HashWithIndifferentAccess>] 用户配置项
      # @param default_attrs [Hash] 默认属性
      # @param default_item_check [Proc] 默认项检查回调
      # @return [Array<HashWithIndifferentAccess>] 合并后的配置项
      def merge_by_name(defaults, configs, default_attrs = {}, default_item_check = nil)
        # 如果配置为空，返回默认配置
        return defaults if configs.blank?

        # 获取所有唯一的名称
        (defaults.pluck(:name) + configs.pluck(:name)).uniq.map do |name|
          # 查找配置项和默认项
          config_item = configs.find { |e| e[:name] == name }
          default_item = defaults.find { |e| e[:name] == name }

          # 如果默认项不存在且检查失败，跳过
          next if default_item.nil? && default_item_check&.call(config_item)

          # 合并默认项和配置项
          (default_item || default_attrs).merge(config_item || {})
        end.compact
      end

      # 合并自定义 SQL 列
      # @param columns [Array<HashWithIndifferentAccess>] 现有列配置
      # @param sql [String] 自定义 SQL 查询
      # @return [Array<HashWithIndifferentAccess>] 合并后的列配置
      def merge_custom_sql_columns(columns, sql)
        # 如果 SQL 为空，返回原列配置
        return columns if sql.blank?

        # 从 SQL 查询中获取列信息
        query_columns = Resources::CustomSqlColumnsCache.call(sql)

        # 创建列索引
        columns_index = columns.index_by { |e| e[:name] }

        # 处理查询列
        merged_columns =
          query_columns.map do |column|
            # 如果列已存在，使用现有列
            existing_column = columns_index.delete(column[:name])

            next existing_column if existing_column

            # 创建新的查询列配置
            column.merge(COLUMN_DEFAULTS).merge(
              access_type: ColumnAccessTypes::READ_ONLY,
              column_source: ColumnSources::QUERY,
              virtual: false
            ).with_indifferent_access
          end

        # 保留反射列
        reflection_columns = columns_index.values.select { |c| c[:column_source] == ColumnSources::REFLECTION }

        # 返回反射列和合并列
        reflection_columns + merged_columns
      end

      # 加载配置
      # 从缓存中加载用户自定义的资源配置
      # @param cache_keys [Hash] 缓存键哈希
      # @return [HashWithIndifferentAccess<String, HashWithIndifferentAccess>] 配置哈希
      def load_configs(cache_keys)
        # 从缓存加载资源配置
        resources = Motor::Configs::LoadFromCache.load_resources(cache_key: cache_keys[:resources])

        # 构建配置哈希（以模型名称为键）
        resources.each_with_object(ActiveSupport::HashWithIndifferentAccess.new) do |resource, acc|
          acc[resource.name] = resource.preferences
        end
      end
    end
  end
end
