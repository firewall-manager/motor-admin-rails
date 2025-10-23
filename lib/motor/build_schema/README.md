# Build Schema 目录说明

本目录包含数据模式构建的核心功能，负责从 Rails 应用生成动态的数据模式配置。

## 文件结构

```
build_schema/
├── active_storage_attachment_schema.rb  # ActiveStorage 附件模式
├── adjust_devise_model_schema.rb        # 调整 Devise 模型模式
├── apply_permissions.rb                 # 应用权限
├── defaults.rb                          # 默认配置
├── find_display_column.rb               # 查找显示列
├── find_icon.rb                         # 查找图标
├── find_searchable_columns.rb           # 查找可搜索列
├── load_from_rails.rb                   # 从 Rails 加载
├── merge_schema_configs.rb              # 合并模式配置
├── reorder_schema.rb                    # 重新排序模式
├── utils.rb                             # 工具方法
└── README.md                           # 本说明文档
```

## 核心功能

### 模式生成
- **Rails 集成** - 从 Rails 应用自动生成数据模式
- **模型分析** - 分析 ActiveRecord 模型的结构和关联
- **字段检测** - 自动检测字段类型、验证器和关联
- **权限应用** - 根据用户权限过滤可访问的字段和操作

### 配置管理
- **默认配置** - 提供合理的默认配置选项
- **自定义配置** - 支持用户自定义模式配置
- **配置合并** - 智能合并默认配置和用户配置
- **配置验证** - 验证配置的有效性和一致性

### 特殊处理
- **ActiveStorage** - 特殊处理文件附件字段
- **Devise 模型** - 调整认证相关模型的显示
- **关联字段** - 处理模型间的关联关系
- **虚拟字段** - 支持虚拟字段和计算字段

## 技术特点

- **自动化** - 最小化手动配置，自动生成大部分配置
- **灵活性** - 支持高度自定义的模式配置
- **性能优化** - 智能缓存和延迟加载
- **类型安全** - 严格的类型检查和验证

## 使用示例

### 生成完整模式
```ruby
# 生成所有模型的模式
schema = Motor::BuildSchema.call

# 生成特定模型的模式
user_schema = Motor::BuildSchema.for_model(User)
```

### 应用权限
```ruby
# 根据用户权限过滤模式
filtered_schema = Motor::BuildSchema.call({}, current_ability)
```

### 自定义配置
```ruby
# 自定义字段配置
config = {
  columns: {
    email: { access_type: 'read_only' },
    password: { access_type: 'hidden' }
  }
}
```

## 配置选项

### 列配置
```ruby
{
  name: 'field_name',           # 字段名
  display_name: 'Display Name', # 显示名称
  column_type: 'string',        # 字段类型
  access_type: 'read_write',     # 访问类型
  default_value: nil,          # 默认值
  reference: 'User',           # 引用模型
  virtual: false,              # 是否虚拟字段
  format: {},                  # 格式化选项
  validators: [],              # 验证器
  description: ''              # 描述
}
```

### 关联配置
```ruby
{
  name: 'association_name',    # 关联名
  display_name: 'Association', # 显示名称
  model_name: 'User',          # 关联模型
  icon: 'user',               # 图标
  visible: true,              # 是否可见
  foreign_key: 'user_id',     # 外键
  primary_key: 'id',          # 主键
  polymorphic: false,         # 是否多态
  options: {}                 # 其他选项
}
```

### 操作配置
```ruby
{
  name: 'action_name',        # 操作名
  display_name: 'Action',     # 显示名称
  action_type: 'custom',      # 操作类型
  apply_on: 'member',         # 应用范围
  visible: true,              # 是否可见
  preferences: {}             # 偏好设置
}
```

## 字段类型

### 基础类型
- `string` - 字符串
- `integer` - 整数
- `float` - 浮点数
- `boolean` - 布尔值
- `datetime` - 日期时间
- `date` - 日期

### 特殊类型
- `reference` - 引用关联
- `textarea` - 文本区域
- `richtext` - 富文本
- `currency` - 货币
- `percentage` - 百分比
- `image` - 图片
- `file` - 文件
- `json` - JSON 数据

### 访问类型
- `read_only` - 只读
- `write_only` - 只写
- `read_write` - 读写
- `hidden` - 隐藏

## 依赖关系

- **ActiveRecord** - Rails ORM 框架
- **ActiveStorage** - 文件存储框架
- **Devise** - 认证框架
- **CanCanCan** - 权限管理

## 注意事项

- 模式生成可能需要较长时间，建议使用缓存
- 复杂关联可能需要手动配置
- 虚拟字段需要特殊处理
- 权限检查可能影响性能
