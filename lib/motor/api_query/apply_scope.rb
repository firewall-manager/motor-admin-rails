# frozen_string_literal: true

module Motor
  module ApiQuery
    # 应用作用域模块，处理查询作用域的应用
    module ApplyScope
      module_function

      # 应用作用域到关联对象
      def call(rel, scope)
        return rel if scope.blank?

        # 转换为符号
        scope_symbol = scope.to_sym

        if rel.klass.defined_scopes.include?(scope_symbol)
          # 如果模型定义了作用域，直接调用
          rel.public_send(scope_symbol)
        else
          # 否则应用过滤作用域
          apply_filter_scope(rel, scope)
        end
      end

      # 应用过滤作用域
      def apply_filter_scope(rel, scope)
        # 查找资源配置
        configs = Motor::Resource.find_by(name: rel.klass.name.underscore)

        return rel unless configs

        # 查找作用域配置
        scope_configs = configs.preferences[:scopes].find { |s| s[:name] == scope }

        return rel unless scope_configs
        return rel unless scope_configs[:preferences]

        # 应用过滤条件
        rel = ApiQuery::Filter.call(rel, scope_configs[:preferences][:filter])

        # 应用排序
        apply_order(rel, scope_configs[:preferences][:sort])
      end

      # 应用排序
      def apply_order(rel, params)
        return rel if params.blank?

        # 获取排序键和顺序
        sort_key, sort_order = params.values_at(:key, :order)

        # 应用排序
        rel.order(sort_key => sort_order)
      end
    end
  end
end
