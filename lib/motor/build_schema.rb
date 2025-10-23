# frozen_string_literal: true

module Motor
  # 构建模式模块，负责生成和管理数据模式配置
  module BuildSchema
    # 列访问类型常量
    module ColumnAccessTypes
      ALL = [
        READ_ONLY = 'read_only',      # 只读
        WRITE_ONLY = 'write_only',    # 只写
        READ_WRITE = 'read_write',    # 读写
        HIDDEN = 'hidden'            # 隐藏
      ].freeze
    end

    # 列类型常量
    module ColumnTypes
      ALL = [
        STRING = 'string',           # 字符串
        INTEGER = 'integer',         # 整数
        FLOAT = 'float',            # 浮点数
        REFERENCE = 'reference',     # 引用
        DATETIME = 'datetime',       # 日期时间
        DATE = 'date',              # 日期
        BOOLEAN = 'boolean',         # 布尔值
        TEXTAREA = 'textarea',       # 文本区域
        RICHTEXT = 'richtext',      # 富文本
        CURRENCY = 'currency',       # 货币
        PERCENTAGE = 'percentage',   # 百分比
        CHANGE = 'change',          # 变化
        CHART = 'chart',            # 图表
        TAG = 'tag',                # 标签
        LINK = 'link',              # 链接
        COLOR = 'color',            # 颜色
        IMAGE = 'image',            # 图片
        FILE = 'file',              # 文件
        JSON = 'json'               # JSON
      ].freeze
    end

    # 列来源常量
    module ColumnSources
      ALL = [
        TABLE = 'table',            # 表
        QUERY = 'query',            # 查询
        REFLECTION = 'reflection'   # 反射
      ].freeze
    end

    # 可搜索的列类型
    SEARCHABLE_COLUMN_TYPES = %i[citext text string bitstring].freeze

    # 默认类型和图标
    DEFAULT_TYPE = 'default'
    DEFAULT_ICON = 'database'

    # 列名访问类型映射（系统字段默认为只读）
    COLUMN_NAME_ACCESS_TYPES = {
      id: ColumnAccessTypes::READ_ONLY,
      created_at: ColumnAccessTypes::READ_ONLY,
      created_on: ColumnAccessTypes::READ_ONLY,
      inserted_at: ColumnAccessTypes::READ_ONLY,
      updated_at: ColumnAccessTypes::READ_ONLY,
      updated_on: ColumnAccessTypes::READ_ONLY,
      modified_at: ColumnAccessTypes::READ_ONLY,
      deleted_at: ColumnAccessTypes::READ_ONLY
    }.with_indifferent_access.freeze

    # 列默认配置
    COLUMN_DEFAULTS = {
      access_type: ColumnAccessTypes::READ_WRITE,
      column_source: ColumnSources::TABLE,
      default_value: nil,
      reference: nil,
      format: {},
      validators: [],
      description: ''
    }.with_indifferent_access

    # 操作默认配置
    ACTION_DEFAULTS = {
      visible: true,
      apply_on: 'member',
      preferences: {}
    }.with_indifferent_access

    # 标签页默认配置
    TAB_DEFAULTS = {
      visible: true,
      tab_type: DEFAULT_TYPE,
      preferences: {}
    }.with_indifferent_access

    # 作用域默认配置
    SCOPE_DEFAULTS = {
      visible: true,
      scope_type: DEFAULT_TYPE,
      preferences: {}
    }.with_indifferent_access

    # 关联默认配置
    ASSOCIATION_DEFAULTS = {
      visible: true,
      icon: DEFAULT_ICON,
      options: {}
    }.with_indifferent_access

    module_function

    # 构建完整的模式配置
    def call(cache_keys = {}, current_ability = nil)
      # 从 Rails 加载基础模式
      schema = LoadFromRails.call
      # 合并配置
      schema = MergeSchemaConfigs.call(schema, cache_keys)
      # 应用权限（如果提供了能力对象）
      schema = ApplyPermissions.call(schema, current_ability) if current_ability

      # 重新排序并返回
      ReorderSchema.call(schema, cache_keys)
    end

    # 为特定模型构建模式
    def for_model(model)
      # 构建模型模式
      schema = Motor::BuildSchema::LoadFromRails.build_model_schema(model)
      # 获取资源配置
      configs = Motor::Resource.find_by(name: schema[:name]).preferences

      # 合并模型配置
      MergeSchemaConfigs.merge_model(schema, configs)
    end
  end
end

require_relative './build_schema/active_storage_attachment_schema'
require_relative './build_schema/adjust_devise_model_schema'
require_relative './build_schema/load_from_rails'
require_relative './build_schema/find_display_column'
require_relative './build_schema/find_icon'
require_relative './build_schema/reorder_schema'
require_relative './build_schema/merge_schema_configs'
require_relative './build_schema/apply_permissions'
require_relative './build_schema/utils'
require_relative './build_schema/defaults'
require_relative './build_schema/find_searchable_columns'
