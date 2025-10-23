# frozen_string_literal: true

module Motor
  module BuildSchema
    # 应用权限模块，根据用户权限过滤架构配置
    module ApplyPermissions
      module_function

      # 应用权限到架构
      # 根据用户权限过滤架构配置，只显示用户有权限访问的内容
      # @param schema [Array<HashWithIndifferentAccess>] 架构配置数组
      # @param ability [CanCan::Ability] 用户权限对象
      # @return [Array<HashWithIndifferentAccess>] 过滤后的架构配置
      def call(schema, ability)
        schema.map do |model|
          klass = model[:class_name].constantize

          # 跳过用户无读取权限的模型
          next unless ability.can?(:read, klass)

          # 过滤关联、列、操作和标签页
          model[:associations] = filter_associations(model[:associations], ability)
          model[:columns] = filter_columns(klass, model[:columns], ability)
          model[:actions] = filter_actions(klass, model[:actions], ability)
          model[:tabs] = filter_tabs(klass, model[:tabs], ability)

          model
        end.compact
      end

      # 过滤关联
      # 只保留用户有读取权限的关联模型
      # @param associations [Array<Hash>] 关联配置数组
      # @param ability [CanCan::Ability] 用户权限对象
      # @return [Array<Hash>] 过滤后的关联配置
      def filter_associations(associations, ability)
        associations.select do |assoc|
          model_class = assoc[:model_name].classify.safe_constantize

          # 只保留用户有读取权限的关联模型
          model_class && ability.can?(:read, model_class)
        end
      end

      # 过滤标签页
      # 根据权限过滤审计和笔记标签页
      # @param _model [Class] 模型类（未使用）
      # @param tabs [Array<Hash>] 标签页配置数组
      # @param ability [CanCan::Ability] 用户权限对象
      # @return [Array<Hash>] 过滤后的标签页配置
      def filter_tabs(_model, tabs, ability)
        # 根据权限过滤审计和笔记标签页
        tabs = tabs.reject { |t| t[:name] == 'audits' } unless ability.can?(:read, Motor::Audit)
        tabs = tabs.reject { |t| t[:name] == 'notes' } unless ability.can?(:read, Motor::Note)

        tabs
      end

      # 过滤列
      # 根据用户权限过滤列，设置适当的访问类型
      # @param model [Class] 模型类
      # @param columns [Array<Hash>] 列配置数组
      # @param ability [CanCan::Ability] 用户权限对象
      # @return [Array<Hash>] 过滤后的列配置
      def filter_columns(model, columns, ability)
        columns.map do |column|
          # 跳过用户无读取权限的列
          next unless ability.can?(:read, model, column[:name])

          # 检查引用模型的权限
          reference_model_name = column.dig(:reference, :model_name)
          model_class = reference_model_name&.classify&.safe_constantize

          # 如果引用模型存在但用户无权限，跳过该列
          next if reference_model_name &&
                  (model_class.nil? || !ability.can?(:read, model_class))

          # 如果用户无更新权限且列不是隐藏的，设置为只读
          if !ability.can?(:update, model, column[:name]) &&
             column[:access_type] != BuildSchema::ColumnAccessTypes::HIDDEN
            column = column.merge(access_type: BuildSchema::ColumnAccessTypes::READ_ONLY)
          end

          column
        end.compact
      end

      # 过滤操作
      # 只保留用户有权限执行的操作
      # @param model [Class] 模型类
      # @param actions [Array<Hash>] 操作配置数组
      # @param ability [CanCan::Ability] 用户权限对象
      # @return [Array<Hash>] 过滤后的操作配置
      def filter_actions(model, actions, ability)
        actions.select do |action|
          # 只保留用户有权限的操作
          ability.can?(action[:name].to_sym, model)
        end
      end
    end
  end
end
