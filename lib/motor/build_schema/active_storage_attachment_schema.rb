# frozen_string_literal: true

module Motor
  module BuildSchema
    # ActiveStorage 附件架构模块，为 ActiveStorage::Attachment 构建专用架构
    module ActiveStorageAttachmentSchema
      module_function

      # 构建 ActiveStorage 附件架构
      # 为 ActiveStorage::Attachment 模型创建专用的架构配置
      # @return [HashWithIndifferentAccess] 附件架构配置哈希
      # rubocop:disable Metrics/MethodLength
      def call
        model = ActiveStorage::Attachment

        {
          # 基本信息配置
          name: model.name.underscore,                    # 模型名称（下划线格式）
          slug: Utils.slugify(model),                     # URL 友好的标识符
          class_name: model.name,                        # 完整的类名
          table_name: model.table_name,                  # 数据库表名
          primary_key: model.primary_key,                # 主键字段名
          display_name: model.model_name.human(count: 2, default: 'Attachments'), # 显示名称
          display_column: 'id',                          # 用于显示的列名
          icon: 'paperclip',                             # 图标名称
          # 列定义配置
          columns: [
            # ID 列
            {
              name: 'id',
              display_name: 'ID',
              column_type: 'integer',
              access_type: 'read_only',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: nil,
              virtual: false
            },
            # 路径列（虚拟列）
            {
              name: 'path',
              display_name: model.human_attribute_name(:path),
              column_type: 'string',
              access_type: 'read_only',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: nil,
              virtual: true
            },
            # 名称列
            {
              name: 'name',
              display_name: model.human_attribute_name(:name),
              column_type: 'string',
              access_type: 'read_write',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: nil,
              virtual: false
            },
            # 记录类型列
            {
              name: 'record_type',
              display_name: model.human_attribute_name(:record_type),
              column_type: 'string',
              access_type: 'read_write',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: nil,
              virtual: false
            },
            # 记录 ID 列（多态关联）
            {
              name: 'record_id',
              display_name: model.human_attribute_name(:record),
              column_type: 'integer',
              access_type: 'read_write',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: {
                name: 'record',
                display_name: model.human_attribute_name(:record),
                model_name: nil,
                reference_type: 'belongs_to',
                foreign_key: 'record_id',
                polymorphic: true
              },
              virtual: false
            },
            # 文件列
            {
              name: 'file',
              display_name: model.human_attribute_name(:file),
              column_type: 'file',
              access_type: 'write_only',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: nil,
              virtual: false
            },
            # 创建时间列
            {
              name: 'created_at',
              display_name: model.human_attribute_name(:created_at),
              column_type: 'datetime',
              access_type: 'read_only',
              default_value: nil,
              validators: [],
              format: {},
              is_array: false,
              reference: nil,
              virtual: false
            }
          ],
          # 关联、作用域和配置
          associations: [],                                 # 关联配置（附件模型通常不需要）
          scopes: [],                                       # 作用域配置
          preferences: {},                                  # 用户偏好设置
          # 操作和标签页配置（排除编辑操作，因为附件通常只读）
          actions: Motor::BuildSchema::Defaults.actions.reject { |e| e[:name] == 'edit' },
          tabs: Motor::BuildSchema::Defaults.tabs,          # 默认标签页配置
          visible: false                                    # 在管理界面中默认隐藏
        }.with_indifferent_access
      end
      # rubocop:enable Metrics/MethodLength
    end
  end
end
