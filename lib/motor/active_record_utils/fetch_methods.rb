# frozen_string_literal: true

module Motor
  module ActiveRecordUtils
    # 获取方法模块，从模型中提取可用的实例方法
    module FetchMethods
      # 排除的方法列表
      EXCLUDE_METHODS = %i[
        password
        current_password
        password_confirmation
        devise_modules
      ].freeze

      module_function

      # 获取模型的可调用方法
      def call(model)
        # 获取模型特有的实例方法（排除父类方法）
        (model.instance_methods(false) - model.superclass.instance_methods).reject do |name|
          # 排除敏感方法
          next true if EXCLUDE_METHODS.include?(name)
          # 排除赋值、查询和 ID 方法
          next true if name.to_s.match?(/(:?=|\?|_id)\z/)
          # 排除验证和自动保存方法
          next true if name.to_s.match?(/\A(?:validate|autosave)_associated_records/)
        end
      end
    end
  end
end
