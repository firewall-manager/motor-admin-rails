# frozen_string_literal: true

module Motor
  # 资源模块，定义资源配置的属性常量
  module Resources
    # 资源属性列表
    RESOURCE_ATTRS = %w[display_name display_column icon custom_sql visible display_primary_key
                        searchable_columns preferences].freeze
    # 列属性列表
    COLUMN_ATTRS = %w[name display_name column_type access_type default_value reference virtual format
                      validators description].freeze
    # 关联属性列表
    ASSOCIATION_ATTRS = %w[name display_name model_name icon visible foreign_key primary_key options virtual
                           polymorphic slug].freeze
    # 作用域属性列表
    SCOPE_ATTRS = %w[name display_name scope_type preferences visible].freeze
    # 操作属性列表
    ACTION_ATTRS = %w[name display_name action_type preferences apply_on visible].freeze
    # 标签页属性列表
    TAB_ATTRS = %w[name display_name tab_type preferences visible].freeze
  end
end

require_relative './resources/fetch_configured_model'
require_relative './resources/persist_configs'
require_relative './resources/custom_sql_columns_cache'
