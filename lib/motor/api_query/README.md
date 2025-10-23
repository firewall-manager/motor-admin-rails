# API Query 目录说明

本目录包含 API 查询处理的核心功能，提供查询参数的解析、排序、分页、过滤和搜索功能。

## 文件结构

```
api_query/
├── apply_scope.rb    # 应用作用域
├── build_json.rb    # 构建 JSON 响应
├── build_meta.rb     # 构建元数据
├── filter.rb         # 查询过滤
├── paginate.rb       # 分页处理
├── search.rb         # 搜索功能
├── sort.rb           # 排序功能
└── README.md        # 本说明文档
```

## 核心功能

### 查询参数处理
- **排序** - 支持多字段排序，包括升序和降序
- **分页** - 提供标准的分页功能，支持页码和每页数量
- **过滤** - 支持复杂的查询过滤条件
- **搜索** - 提供全文搜索和字段搜索功能
- **作用域** - 支持预定义的作用域应用

### 响应构建
- **JSON 构建** - 构建标准化的 JSON API 响应
- **元数据** - 生成分页和查询相关的元数据
- **数据格式化** - 格式化查询结果为前端友好的格式

## 技术特点

- **链式调用** - 支持查询条件的链式组合
- **性能优化** - 智能的查询优化和缓存机制
- **类型安全** - 严格的参数类型验证
- **可扩展性** - 模块化设计，易于扩展新功能

## 使用示例

### 基本查询
```ruby
# 应用所有查询参数
result = Motor::ApiQuery.call(User.all, params)
```

### 排序查询
```ruby
# 按创建时间降序排序
sorted_users = Motor::ApiQuery::Sort.call(User.all, 'created_at desc')
```

### 分页查询
```ruby
# 分页处理
paginated_users = Motor::ApiQuery::Paginate.call(User.all, page: 2)
```

### 过滤查询
```ruby
# 过滤活跃用户
filtered_users = Motor::ApiQuery::Filter.call(User.all, { status: 'active' })
```

### 搜索查询
```ruby
# 搜索用户名
search_results = Motor::ApiQuery::Search.call(User.all, 'john')
```

## 参数格式

### 排序参数
```ruby
# 单个字段排序
sort: 'name'

# 多个字段排序
sort: 'name,created_at desc'

# 降序排序
sort: 'created_at desc'
```

### 分页参数
```ruby
# 页码
page: 1

# 每页数量（在控制器中设置）
per_page: 20
```

### 过滤参数
```ruby
# 简单过滤
filter: { status: 'active', role: 'admin' }

# 范围过滤
filter: { created_at: { gte: '2023-01-01', lte: '2023-12-31' } }

# 包含过滤
filter: { id: { in: [1, 2, 3] } }
```

### 搜索参数
```ruby
# 全文搜索
q: 'search term'

# 字段搜索
search: { name: 'john', email: 'gmail' }
```

## 响应格式

### 成功响应
```json
{
  "data": [...],
  "meta": {
    "total": 100,
    "page": 1,
    "per_page": 20,
    "total_pages": 5
  }
}
```

### 错误响应
```json
{
  "error": "Invalid query parameters",
  "details": {...}
}
```

## 依赖关系

- **ActiveRecord** - Rails ORM 框架
- **Kaminari** - 分页处理
- **Ransack** - 搜索和过滤功能

## 注意事项

- 查询参数需要适当的验证和清理
- 大量数据查询时注意性能优化
- 搜索功能可能需要全文索引支持
- 建议设置合理的分页限制
