# frozen_string_literal: true

module Motor
  module Resources
    # 获取配置模型模块
    # 负责根据配置构建和缓存模型类，为Motor Admin提供动态模型配置功能
    # 支持自定义SQL、关联关系、列配置等高级功能
    module FetchConfiguredModel
      # 模型缓存哈希，用于存储已配置的模型类
      # 避免重复构建相同的配置模型，提高性能
      CACHE_HASH = ActiveSupport::HashWithIndifferentAccess.new

      # 多对多连接模型前缀
      # Rails自动生成的HABTM连接表模型使用此前缀
      HAS_AND_BELONGS_TO_MANY_JOIN_MODEL_PREFIX = 'HABTM_'

      module_function

      # 获取配置的模型
      # 根据资源配置动态构建模型类，支持自定义SQL、关联、列等配置
      # @param model [Class] 原始模型类
      # @param cache_key [String] 缓存键，用于标识不同的配置版本
      # @return [Class] 配置后的模型类
      def call(model, cache_key:)
        # 从缓存中加载资源配置
        configs = Motor::Configs::LoadFromCache.load_resources(cache_key: cache_key)

        # ActiveStorage附件模型不需要配置
        return model if model.name == 'ActiveStorage::Attachment'
        # STI模型不需要配置
        return model if sti_model?(model)

        # 尝试从缓存获取，如果不存在则构建新模型
        maybe_fetch_from_cache(
          model,
          cache_key.to_s + model.object_id.to_s,
          -> { build_configured_model_from_configs(model, configs) },
          ->(klass) { configure_reflection_classes(klass, cache_key) }
        )
      end

      # 构建配置模型
      # 根据配置创建新的模型类，继承原始模型并应用自定义配置
      # @param model [Class] 原始模型类
      # @param config [Hash] 配置哈希
      # @return [Class] 配置后的模型类
      def build_configured_model(model, config)
        # 创建新类继承原始模型
        klass = Class.new(model)
        # 如果是抽象类，禁用继承列
        klass.inheritance_column = nil if model.superclass.abstract_class

        # 定义类属性（表名、模型名等）
        define_class_properties(klass, model)

        # 定义列哈希（用于自定义SQL查询）
        define_columns_hash(klass, config)
        # 定义默认作用域（自定义SQL）
        define_default_scope(klass, config)
        # 定义列反射（关联关系）
        define_column_reflections(klass, config)
        # 定义关联关系
        define_associations(klass, config)
        # 定义可搜索列方法
        define_searchable_columns_method(klass, config)

        klass
      end

      # 定义默认作用域
      # 如果配置了自定义SQL，则将其作为默认查询作用域
      # @param klass [Class] 模型类
      # @param config [Hash] 配置哈希
      # @return [Class] 模型类
      def define_default_scope(klass, config)
        return klass if config[:custom_sql].blank?

        # 存储自定义SQL到实例变量
        klass.instance_variable_set(:@__motor_custom_sql, config[:custom_sql].squish.delete_suffix(';'))

        # 定义默认作用域，使用自定义SQL作为查询源
        klass.instance_eval do
          default_scope do
            from(Arel.sql("(#{self.klass.instance_variable_get(:@__motor_custom_sql)})")
                     .as(connection.quote_column_name(table_name)))
          end
        end

        klass
      end

      # 定义审计类
      # 为模型添加审计功能，记录数据变更
      # @param klass [Class] 模型类
      # @return [Class] 模型类
      def define_audited_class(klass)
        # 保存原始审计类
        default_audit_class = Audited.audit_class

        # 设置Motor审计类
        Audited.audit_class = 'Motor::Audit'

        # 为模型添加审计功能
        klass.audited

        klass
      ensure
        # 恢复原始审计类
        Audited.audit_class = default_audit_class
      end

      # 定义类属性
      # 设置模型的基本属性，包括表名、模型名等
      # @param klass [Class] 新模型类
      # @param model [Class] 原始模型类
      # @return [Class] 模型类
      def define_class_properties(klass, model)
        # 为模型添加审计功能（除了审计模型本身）
        define_audited_class(klass) unless [Audited::Audit, Motor::Audit].include?(model)

        # 设置表名
        klass.table_name = model.table_name

        # 存储原始模型名
        klass.instance_variable_set(:@__motor_model_name, model.name)

        # 定义类方法，使匿名类具有正确的名称显示
        klass.instance_eval do
          def name
            @__motor_model_name
          end

          def inspect
            super.gsub(/\#<Class:0x\w+>/, name)
          end

          def to_s
            super.gsub(/\#<Class:0x\w+>/, name)
          end

          def anonymous?
            true
          end
        end

        klass
      end

      # 定义可搜索列方法
      # 为模型添加可搜索列配置
      # @param klass [Class] 模型类
      # @param config [Hash] 配置哈希
      def define_searchable_columns_method(klass, config)
        return if config[:searchable_columns].blank?

        # 存储可搜索列配置
        klass.instance_variable_set(:@__motor_searchable_columns, config[:searchable_columns])

        # 定义获取可搜索列的方法
        klass.instance_eval do
          def motor_searchable_columns
            @__motor_searchable_columns
          end
        end
      end

      # 定义列哈希
      # 为自定义SQL查询定义列信息
      # @param klass [Class] 模型类
      # @param config [Hash] 配置哈希
      # @return [Class] 模型类
      def define_columns_hash(klass, config)
        return klass if config[:custom_sql].blank?

        # 获取自定义SQL的列信息
        columns = Resources::CustomSqlColumnsCache.call(config[:custom_sql])

        base_column = klass.connection.schema_cache.columns_hash(klass.table_name).first.last

        columns_hash =
          columns.each_with_object({}) do |column, acc|
            acc[column[:name]] =
              if Rails.version.to_f >= 7.2
                base_column.class.new(
                  column[:name],
                  nil,
                  base_column.sql_type_metadata.class.new(
                  ActiveRecord::ConnectionAdapters::SqlTypeMetadata.new(sql_type: column[:column_type],
                                                                        type: column[:column_type].to_sym))
                )
              else
                ActiveRecord::ConnectionAdapters::Column.new(
                  column[:name],
                  nil,
                  ActiveRecord::ConnectionAdapters::SqlTypeMetadata.new(sql_type: column[:column_type],
                                                                        type: column[:column_type].to_sym)
                )
              end
          end

        klass.instance_variable_set(:@__motor_custom_sql_columns_hash, columns_hash)

        # rubocop:disable Naming/MemoizedInstanceVariableName
        klass.instance_eval do
          def columns_hash
            @__motor__columns_hash ||= @__motor_custom_sql_columns_hash.merge(super)
          end
        end
        # rubocop:enable Naming/MemoizedInstanceVariableName
      end

      # 定义列反射
      # 为配置的列定义关联关系反射
      # @param klass [Class] 模型类
      # @param config [Hash] 配置哈希
      def define_column_reflections(klass, config)
        # 遍历配置的列
        config.fetch(:columns, []).each do |column|
          reference = column[:reference]

          # 跳过没有引用配置的列
          next if reference.blank?

          # 根据引用类型定义不同的关联关系
          if reference[:reference_type] == 'belongs_to'
            define_belongs_to_reflection(klass, reference)
          else
            define_has_one_reflection(klass, reference)
          end
        end
      end

      # 定义belongs_to关联反射
      # 为模型定义belongs_to关联关系
      # @param klass [Class] 模型类
      # @param config [Hash] 关联配置
      def define_belongs_to_reflection(klass, config)
        klass.belongs_to(config[:name].to_sym,
                         class_name: config[:model_name]&.classify,
                         foreign_key: config[:foreign_key],
                         polymorphic: config[:polymorphic],
                         primary_key: config[:primary_key],
                         optional: true)
      end

      # 定义has_one关联反射
      # 为模型定义has_one关联关系，支持ActiveStorage附件
      # @param klass [Class] 模型类
      # @param config [Hash] 关联配置
      def define_has_one_reflection(klass, config)
        # 处理ActiveStorage附件关联
        if config[:model_name] == 'active_storage/attachment'
          klass.has_one_attached(config[:name].delete_suffix('_attachment').to_sym)
        else
          # 构建关联选项
          options = {
            **klass.reflections[config[:name]]&.options.to_h,
            class_name: config[:model_name].classify,
            foreign_key: config[:foreign_key],
            primary_key: config[:primary_key],
            **config[:options].to_h
          }.symbolize_keys

          # 定义has_one关联
          klass.has_one(config[:name].to_sym, **options)
        end
      end

      # 配置反射类
      # 为模型的关联关系配置对应的模型类
      # @param klass [Class] 模型类
      # @param cache_key [String] 缓存键
      # @return [Class] 模型类
      def configure_reflection_classes(klass, cache_key)
        # 遍历所有反射关系
        klass._reflections.each do |key, ref|
          # 跳过不需要配置的反射
          next unless configure_reflection_class?(ref)

          # 复制反射对象
          ref_dup = ref.dup

          # 配置反射的类
          if ref.klass.name == klass.name
            # 如果是自引用，使用当前类
            ref_dup.instance_variable_set(:@klass, klass)
          else
            # 递归配置关联的模型类
            ref_dup.instance_variable_set(:@klass, call(ref.klass, cache_key: cache_key))
          end

          # 更新反射关系
          klass.reflections[key] = ref_dup
        end

        # 更新反射哈希
        klass._reflections = klass.reflections
        # Rails 7.2+需要符号化键
        klass._reflections.symbolize_keys! if Rails::VERSION::STRING.to_f >= 7.2

        klass
      end

      # 定义关联关系
      # 为模型定义虚拟关联关系
      # @param klass [Class] 模型类
      # @param config [Hash] 配置哈希
      def define_associations(klass, config)
        # 遍历配置的关联关系
        config.fetch(:associations, []).each do |association|
          # 只处理虚拟关联
          next unless association[:virtual]

          # 标准化关联参数
          options = normalize_association_params(association)

          # 提取过滤器配置
          filters = options.delete(:filters)

          # 定义关联关系
          define_association(klass, association[:name], options, filters)
        end
      end

      # 定义单个关联关系
      # 根据配置定义具体的关联关系，支持ActiveStorage和过滤条件
      # @param klass [Class] 模型类
      # @param name [String] 关联名称
      # @param options [Hash] 关联选项
      # @param filters [Hash] 过滤器配置
      def define_association(klass, name, options, filters)
        # 处理ActiveStorage附件关联
        if options[:class_name] == 'ActiveStorage::Attachment'
          klass.has_many_attached name.delete_suffix('_attachments').to_sym
        elsif filters.present?
          # 带过滤器的has_many关联
          klass.has_many(name.to_sym, lambda {
                                        Motor::ApiQuery::Filter.apply_filters(all, filters).distinct
                                      }, **options.symbolize_keys)
        else
          # 普通has_many关联
          klass.has_many(name.to_sym, **options.symbolize_keys)
        end
      end

      # 标准化关联参数
      # 将关联配置参数转换为Rails关联选项
      # @param params [Hash] 关联参数
      # @return [Hash] 标准化后的关联选项
      def normalize_association_params(params)
        # 基础关联选项
        options = params.slice(:foreign_key, :primary_key).merge(dependent: :destroy)

        # 设置类名
        options[:class_name] = params[:model_name].classify
        # 处理多态关联
        options[:as] = params[:foreign_key].delete_suffix('_id') if params[:polymorphic]

        # 合并额外选项
        options.merge(params[:options] || {})
      end

      # 尝试从缓存获取模型
      # 实现缓存机制，避免重复构建相同的配置模型
      # @param model [Class] 原始模型类
      # @param cache_key [String] 缓存键
      # @param miss_cache_block [Proc] 缓存未命中时的处理块
      # @param postprocess_block [Proc] 后处理块
      # @return [Class] 配置后的模型类
      def maybe_fetch_from_cache(model, cache_key, miss_cache_block, postprocess_block)
        # 没有缓存键时直接执行处理块
        return miss_cache_block.call unless cache_key

        # 检查缓存中是否存在对应的模型
        if CACHE_HASH[model.name] && CACHE_HASH[model.name][:key] == cache_key
          # 返回缓存的模型
          CACHE_HASH[model.name][:value]
        else
          # 缓存未命中，执行处理块构建新模型
          result = miss_cache_block.call

          # 将结果存入缓存
          CACHE_HASH[model.name] = { key: cache_key, value: result }

          # 执行后处理
          postprocess_block.call(result)
        end
      end

      # 从配置构建模型
      # 根据资源配置构建配置模型，如果没有配置则创建基础模型
      # @param model [Class] 原始模型类
      # @param configs [Array] 资源配置数组
      # @return [Class] 配置后的模型类
      def build_configured_model_from_configs(model, configs)
        # 查找对应的资源配置
        resource_config = configs.find { |r| r.name == model.name.underscore }

        if resource_config
          # 有配置时构建完整配置模型
          build_configured_model(model, resource_config.preferences)
        else
          # 无配置时只定义基础类属性
          define_class_properties(Class.new(model), model)
        end
      end

      # 判断是否需要配置反射类
      # 检查反射关系是否需要配置对应的模型类
      # @param ref [ActiveRecord::Reflection] 反射对象
      # @return [Boolean] 是否需要配置
      def configure_reflection_class?(ref)
        begin
          # 检查反射是否有对应的类
          return false unless ref.klass
        rescue StandardError
          # 获取类时出错，跳过配置
          return false
        end

        # 跳过匿名类
        return false if ref.klass.anonymous?
        # 跳过HABTM连接表模型
        return false if ref.klass.name.demodulize.starts_with?(HAS_AND_BELONGS_TO_MANY_JOIN_MODEL_PREFIX)

        true
      end

      # 判断是否为STI模型
      # 检查模型是否使用了单表继承（Single Table Inheritance）
      # @param model [Class] 模型类
      # @return [Boolean] 是否为STI模型
      def sti_model?(model)
        # 检查父类不是抽象类且存在继承列
        !model.superclass.abstract_class && model.columns_hash[model.inheritance_column.to_s]
      end
    end
  end
end
