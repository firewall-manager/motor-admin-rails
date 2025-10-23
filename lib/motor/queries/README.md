# Queries 目录说明

本目录包含查询处理的核心功能，提供 SQL 查询的渲染、执行和持久化。

## 文件结构

```
queries/
├── persistance.rb           # 查询持久化
├── postgresql_exec_query.rb # PostgreSQL 执行查询
├── render_sql_template.rb   # 渲染 SQL 模板
├── run_query.rb            # 运行查询
└── README.md               # 本说明文档
```

## 核心功能

### SQL 模板渲染
- **变量替换** - 支持查询中的变量替换
- **模板语法** - 提供灵活的模板语法
- **安全处理** - 防止 SQL 注入攻击
- **错误处理** - 完善的错误处理和验证

### 查询执行
- **数据库适配** - 支持多种数据库
- **PostgreSQL 优化** - 针对 PostgreSQL 的优化
- **结果处理** - 处理查询结果和元数据
- **性能监控** - 查询性能监控和优化

### 持久化操作
- **查询保存** - 保存查询配置到数据库
- **版本管理** - 支持查询的版本控制
- **权限控制** - 基于用户权限的查询访问
- **缓存机制** - 查询结果的智能缓存

## 技术特点

- **安全性** - 严格的 SQL 注入防护
- **性能** - 优化的查询执行和缓存
- **灵活性** - 支持复杂的查询模板
- **可扩展性** - 模块化设计，易于扩展

## 使用示例

### 基本查询执行
```ruby
# 执行简单查询
result = Motor::Queries::RunQuery.call(query)

# 执行带变量的查询
result = Motor::Queries::RunQuery.call(query, variables: { user_id: 1 })
```

### SQL 模板渲染
```ruby
# 渲染 SQL 模板
sql = Motor::Queries::RenderSqlTemplate.call(template, variables)

# 示例模板
template = "SELECT * FROM users WHERE id = {{user_id}}"
variables = { user_id: 1 }
# 结果: "SELECT * FROM users WHERE id = 1"
```

### 查询持久化
```ruby
# 保存查询
query = Motor::Queries::Persistance.save_query({
  name: 'Active Users',
  sql_body: 'SELECT * FROM users WHERE active = true',
  preferences: { description: 'Get all active users' }
})
```

## SQL 模板语法

### 变量替换
```sql
-- 基本变量
SELECT * FROM users WHERE id = {{user_id}}

-- 条件变量
SELECT * FROM users 
WHERE 1=1
{{#if status}}
  AND status = '{{status}}'
{{/if}}

-- 循环变量
SELECT * FROM users 
WHERE id IN ({{#each user_ids}}{{this}}{{#unless @last}},{{/unless}}{{/each}})
```

### 安全变量
```sql
-- 字符串变量（自动转义）
SELECT * FROM users WHERE name = '{{name}}'

-- 数字变量（类型安全）
SELECT * FROM users WHERE age > {{min_age}}

-- 日期变量（格式验证）
SELECT * FROM users WHERE created_at > '{{start_date}}'
```

## 查询配置

### 基本配置
```ruby
{
  name: 'query_name',           # 查询名称
  sql_body: 'SELECT ...',        # SQL 语句
  description: 'Query description', # 描述
  preferences: {                 # 偏好设置
    description: 'User query',
    variables: [
      { name: 'user_id', type: 'integer', default: 1 }
    ]
  }
}
```

### 变量配置
```ruby
{
  name: 'variable_name',         # 变量名
  type: 'string',               # 变量类型
  default: 'default_value',     # 默认值
  required: true,               # 是否必需
  description: 'Variable description' # 描述
}
```

## 数据库支持

### PostgreSQL
- 完整的 PostgreSQL 支持
- 优化的查询执行
- 特殊数据类型处理
- 性能监控和优化

### 其他数据库
- MySQL 支持
- SQLite 支持
- 通用 SQL 支持
- 数据库特定优化

## 安全特性

### SQL 注入防护
- 参数化查询
- 输入验证和清理
- 类型安全检查
- 权限验证

### 访问控制
- 基于角色的访问控制
- 查询权限管理
- 数据行级安全
- 审计日志

## 性能优化

### 查询缓存
- 结果缓存
- 查询计划缓存
- 智能缓存失效
- 内存使用优化

### 执行优化
- 查询计划分析
- 索引建议
- 性能监控
- 慢查询检测

## 依赖关系

- **ActiveRecord** - 数据库连接和查询
- **PostgreSQL** - 数据库适配器
- **Mustache** - 模板引擎
- **Rails Cache** - 缓存管理

## 注意事项

- SQL 模板需要仔细验证
- 大量数据查询可能影响性能
- 变量类型必须正确匹配
- 建议在生产环境中测试所有查询
