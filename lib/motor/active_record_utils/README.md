# Active Record Utils 目录说明

本目录包含 ActiveRecord 相关的工具类和扩展，提供数据库操作和 CSV 导出的实用方法。

## 文件结构

```
active_record_utils/
├── action_text_attribute_patch.rb      # ActionText 属性补丁
├── active_record_connection_column_patch.rb  # ActiveRecord 连接列补丁
├── active_record_filter.rb             # ActiveRecord 过滤器
├── active_storage_blob_patch.rb         # ActiveStorage Blob 补丁
├── active_storage_links_extension.rb   # ActiveStorage 链接扩展
├── defined_scopes_extension.rb         # 定义作用域扩展
├── fetch_methods.rb                    # 获取方法
├── types.rb                            # 类型定义
└── README.md                          # 本说明文档
```

## 核心功能

### 数据库操作工具
- **主键序列重置** - 支持 PostgreSQL 和其他数据库的主键序列重置
- **CSV 导出** - 为关联对象生成 CSV 数据，支持查询优化
- **查询加载** - 智能加载查询结果，支持自定义导出查询

### ActiveRecord 扩展
- **ActionText 支持** - 为 ActionText 属性提供补丁功能
- **ActiveStorage 扩展** - 扩展 ActiveStorage 的 Blob 和链接功能
- **连接补丁** - 为 ActiveRecord 连接提供列相关的补丁
- **过滤器** - 提供 ActiveRecord 查询过滤功能

### 作用域和查询
- **作用域扩展** - 为模型提供动态作用域功能
- **获取方法** - 提供数据获取的实用方法
- **类型定义** - 定义常用的数据类型和常量

## 技术特点

- **数据库兼容性** - 支持多种数据库的特定功能
- **性能优化** - 提供查询优化和缓存机制
- **扩展性** - 模块化设计，易于扩展和维护
- **安全性** - 包含数据验证和安全检查

## 使用示例

### 重置主键序列
```ruby
Motor::ActiveRecordUtils.reset_id_sequence!(User)
```

### 生成 CSV 数据
```ruby
csv_data = Motor::ActiveRecordUtils.generate_csv_for_relation(User.all)
```

### 加载查询结果
```ruby
result = Motor::ActiveRecordUtils.load_query_for_csv(User.where(active: true))
```

## 依赖关系

- **ActiveRecord** - Rails 的 ORM 框架
- **ActiveStorage** - Rails 的文件存储框架
- **ActionText** - Rails 的富文本框架
- **CSV** - Ruby 标准库的 CSV 处理

## 注意事项

- 使用前确保数据库连接正常
- CSV 导出功能需要适当的查询优化
- 扩展功能可能影响 ActiveRecord 的默认行为
- 建议在生产环境中测试所有功能
