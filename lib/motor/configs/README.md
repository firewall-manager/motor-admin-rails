# Configs 目录说明

本目录包含配置管理的核心功能，处理系统配置的存储、同步和缓存。

## 文件结构

```
configs/
├── build_configs_hash.rb    # 构建配置哈希
├── build_ui_app_tag.rb      # 构建 UI 应用标签
├── load_from_cache.rb        # 从缓存加载
├── sync_from_file.rb         # 从文件同步
├── sync_from_hash.rb         # 从哈希同步
├── sync_middleware.rb        # 同步中间件
├── sync_with_remote.rb       # 远程同步
├── write_to_file.rb          # 写入文件
└── README.md                # 本说明文档
```

## 核心功能

### 配置存储
- **文件存储** - 将配置保存到 YAML 文件
- **数据库存储** - 将配置保存到数据库
- **缓存管理** - 提供配置的缓存机制
- **版本控制** - 支持配置的版本管理

### 配置同步
- **文件同步** - 从配置文件同步到数据库
- **远程同步** - 从远程服务器同步配置
- **哈希同步** - 从内存哈希同步配置
- **中间件同步** - 通过中间件自动同步

### 配置构建
- **哈希构建** - 构建配置的哈希表示
- **UI 标签** - 为 UI 应用构建标签
- **缓存加载** - 从缓存中加载配置
- **文件写入** - 将配置写入文件

## 技术特点

- **多源同步** - 支持多种配置来源的同步
- **实时更新** - 支持配置的实时更新和生效
- **缓存优化** - 智能缓存减少数据库查询
- **版本管理** - 完整的配置版本控制

## 使用示例

### 基本配置操作
```ruby
# 清除所有配置
Motor::Configs.clear

# 获取配置文件路径
file_path = Motor::Configs.file_path
```

### 配置同步
```ruby
# 从文件同步配置
Motor::Configs::SyncFromFile.call

# 从远程同步配置
Motor::Configs::SyncWithRemote.call

# 从哈希同步配置
Motor::Configs::SyncFromHash.call(config_hash)
```

### 配置构建
```ruby
# 构建配置哈希
config_hash = Motor::Configs::BuildConfigsHash.call

# 从缓存加载配置
config = Motor::Configs::LoadFromCache.call

# 写入配置文件
Motor::Configs::WriteToFile.call(config)
```

## 配置格式

### YAML 格式
```yaml
resources:
  - name: users
    display_name: Users
    model_name: User
    columns:
      - name: email
        display_name: Email
        column_type: string
        access_type: read_write
```

### 哈希格式
```ruby
{
  resources: [
    {
      name: 'users',
      display_name: 'Users',
      model_name: 'User',
      columns: [
        {
          name: 'email',
          display_name: 'Email',
          column_type: 'string',
          access_type: 'read_write'
        }
      ]
    }
  ]
}
```

## 同步机制

### 文件同步
- 从 `config/motor.yml` 读取配置
- 解析 YAML 格式
- 验证配置有效性
- 保存到数据库

### 远程同步
- 通过 HTTP API 获取配置
- 支持认证和授权
- 处理网络错误和重试
- 验证远程配置格式

### 中间件同步
- 自动检测配置变更
- 实时同步到数据库
- 支持批量操作
- 错误处理和日志记录

## 缓存策略

### 内存缓存
- 生产环境使用内存缓存
- 开发环境禁用缓存
- 缓存大小限制
- 自动过期机制

### 缓存键
- 基于配置内容的哈希
- 支持版本控制
- 避免缓存冲突
- 智能失效机制

## 依赖关系

- **ActiveRecord** - 数据库操作
- **YAML** - 配置文件解析
- **Net::HTTP** - 远程同步
- **Rails Cache** - 缓存管理

## 注意事项

- 配置文件格式必须正确
- 同步操作可能影响性能
- 远程同步需要网络连接
- 缓存失效需要手动处理
