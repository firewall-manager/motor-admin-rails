# frozen_string_literal: true

module Motor
  module ActiveRecordUtils
    # 定义作用域扩展模块，为 ActiveRecord 模型添加作用域跟踪功能
    module DefinedScopesExtension
      # 当子类继承时，复制父类的作用域
      def inherited(subclass)
        super

        subclass.instance_variable_set(:@__scopes__, subclass.superclass.instance_variable_get(:@__scopes__).dup)
      end

      # 定义作用域时，记录作用域名称
      def scope(name, _body)
        (@__scopes__ ||= []) << name.to_sym

        super
      end

      # 获取所有定义的作用域
      def defined_scopes
        @__scopes__ || []
      end
    end
  end
end

# 在 ActiveRecord 加载时扩展此模块
ActiveSupport.on_load(:active_record) { extend Motor::ActiveRecordUtils::DefinedScopesExtension }
