# frozen_string_literal: true

module Motor
  # 重新排序架构模块，根据配置对架构元素进行排序
  module ReorderSchema
    # 列默认排序权重
    COLUMNS_DEFAULT_ORDER_WEIGHTS = {
      id: 0,
      updated_at: 2,
      edited_at: 2,
      created_at: 3,
      inserted_at: 3,
      deleted_at: 4,
      archived_at: 4
    }.with_indifferent_access

    # 列默认排序权重
    COLUMNS_DEFAULT_ORDER_WEIGHT = 1

    module_function

    # 重新排序架构
    # 根据用户配置对架构元素进行排序
    # @param schema [Array<HashWithIndifferentAccess>] 架构配置数组
    # @param cache_keys [Hash] 缓存键哈希
    # @return [Array<HashWithIndifferentAccess>] 排序后的架构配置数组
    def call(schema, cache_keys = {})
      # 加载配置
      configs = load_configs(cache_keys)

      # 按名称排序架构（整体排序）
      schema = sort_by_name(schema, configs['resources.order'])

      # 重新排序每个模型的内部元素
      schema.map { |model| reorder_model(model, configs) }
    end

    # 重新排序模型
    # 对单个模型的各个组件进行排序
    # @param model [HashWithIndifferentAccess] 模型架构
    # @param configs [Hash] 配置哈希
    # @return [HashWithIndifferentAccess] 排序后的模型架构
    def reorder_model(model, configs)
      order_configs = build_order_configs(model[:name], configs)

      model.merge(
        columns: sort_by_name(sort_columns(model[:columns]), order_configs[:columns], sort_alphabetically: false),
        associations: sort_by_name(model[:associations], order_configs[:associations]),
        actions: sort_by_name(model[:actions], order_configs[:actions], sort_alphabetically: false),
        tabs: sort_by_name(model[:tabs], order_configs[:tabs], sort_alphabetically: false),
        scopes: sort_by_name(model[:scopes], order_configs[:scopes])
      )
    end

    # 构建排序配置
    # 为特定模型构建各组件的排序配置
    # @param model_name [String] 模型名称
    # @param configs [Hash] 配置哈希
    # @return [Hash] 排序配置哈希
    def build_order_configs(model_name, configs)
      {
        columns: configs["resources.#{model_name}.columns.order"],
        associations: configs["resources.#{model_name}.associations.order"],
        actions: configs["resources.#{model_name}.actions.order"],
        tabs: configs["resources.#{model_name}.tabs.order"],
        scopes: configs["resources.#{model_name}.scopes.order"]
      }
    end

    # 按名称排序
    # 根据配置的排序规则对列表进行排序
    # @param list [Array<HashWithIndifferentAccess>] 要排序的列表
    # @param order [Array<String>] 排序顺序配置
    # @param sort_alphabetically [Boolean] 是否按字母顺序排序
    # @return [Array<HashWithIndifferentAccess>] 排序后的列表
    def sort_by_name(list, order, sort_alphabetically: true)
      return list if order.blank? && !sort_alphabetically

      list.sort_by do |item|
        if order.present?
          order.index(item[:name]) || Float::MAX
        else
          item[:display_name].to_s
        end
      end
    end

    # 排序列
    # 根据预定义的权重对列进行排序
    # @param columns [Array<HashWithIndifferentAccess>] 列配置数组
    # @return [Array<HashWithIndifferentAccess>] 排序后的列配置数组
    def sort_columns(columns)
      columns.each_with_object([]) do |column, acc|
        weight = COLUMNS_DEFAULT_ORDER_WEIGHTS.fetch(column[:name], COLUMNS_DEFAULT_ORDER_WEIGHT)

        (acc[weight] ||= []) << column
      end.flatten.compact
    end

    # 加载配置
    # 从缓存中加载排序配置
    # @param cache_keys [Hash] 缓存键哈希
    # @return [Hash<String, HashWithIndifferentAccess>] 配置哈希
    def load_configs(cache_keys = {})
      configs = Motor::Configs::LoadFromCache.load_configs(cache_key: cache_keys[:configs])

      configs.each_with_object({}) do |config, acc|
        acc[config.key] = config.value
      end
    end
  end
end
