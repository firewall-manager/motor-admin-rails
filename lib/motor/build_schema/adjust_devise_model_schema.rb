# frozen_string_literal: true

module Motor
  module BuildSchema
    # 调整 Devise 模型架构模块，为 Devise 认证模型调整列访问权限
    module AdjustDeviseModelSchema
      # 隐藏的列（敏感信息）
      HIDDEN_COLUMNS = %w[
        encrypted_password
        reset_password_token
        confirmation_token
      ].freeze

      # 只读列（系统自动管理）
      READ_ONLY_COLUMNS = %w[
        reset_password_sent_at
        remember_created_at
        sign_in_count
        current_sign_in_at
        last_sign_in_at
        current_sign_in_ip
        last_sign_in_ip
        confirmed_at
        confirmation_sent_at
      ].freeze

      module_function

      # 调整 Devise 模型架构
      # 根据 Devise 模块配置调整用户模型的列访问权限
      # @param schema [HashWithIndifferentAccess] 模型架构配置
      # @param devise_modules [Array<Symbol>] 启用的 Devise 模块列表
      # @return [HashWithIndifferentAccess] 调整后的架构配置
      def call(schema, devise_modules)
        # 修改列访问类型（隐藏敏感信息，设置只读字段）
        modify_column_access_types!(schema[:columns])
        # 如果包含数据库认证模块，添加密码列
        add_password_column!(schema[:columns]) if devise_modules.include?(:database_authenticatable)

        schema
      end

      # 修改列访问类型
      # 根据列名设置适当的访问权限（隐藏敏感信息，只读系统字段）
      # @param columns [Array<Hash>] 列配置数组
      def modify_column_access_types!(columns)
        columns.each do |column|
          column[:access_type] =
            case column[:name]
            when *HIDDEN_COLUMNS
              # 隐藏敏感列（如加密密码、重置令牌等）
              ColumnAccessTypes::HIDDEN
            when *READ_ONLY_COLUMNS
              # 设置只读列（如登录时间、确认时间等系统管理字段）
              ColumnAccessTypes::READ_ONLY
            else
              # 保持原有访问类型
              column[:access_type]
            end
        end
      end

      # 添加密码列
      # 为数据库认证模块添加虚拟密码列
      # @param columns [Array<Hash>] 列配置数组
      def add_password_column!(columns)
        columns << {
          name: 'password',                              # 列名
          display_name: I18n.t('motor.password'),       # 显示名称
          column_type: 'string',                        # 列类型
          access_type: 'write_only',                    # 只写访问（密码不显示）
          default_value: nil,                           # 默认值
          validators: [],                               # 验证器
          virtual: true                                 # 虚拟列（不存在于数据库中）
        }
      end
    end
  end
end
