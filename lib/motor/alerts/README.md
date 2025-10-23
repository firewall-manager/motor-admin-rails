# Alerts 目录说明

本目录包含警报系统的核心功能，处理警报的调度、缓存、持久化和 Slack 发送。

## 文件结构

```
alerts/
├── persistance.rb           # 警报持久化
├── scheduled_alerts_cache.rb # 计划警报缓存
├── scheduler.rb             # 警报调度器
├── slack_sender.rb          # Slack 发送器
└── README.md               # 本说明文档
```

## 核心功能

### 警报调度
- **定时执行** - 基于 Cron 表达式的定时警报执行
- **任务管理** - 管理警报任务的创建、更新和删除
- **错误处理** - 处理警报执行过程中的错误和异常

### 缓存管理
- **计划缓存** - 缓存计划执行的警报，提高性能
- **状态管理** - 管理警报的执行状态和结果
- **过期处理** - 处理过期警报的清理和更新

### 持久化操作
- **数据存储** - 将警报配置持久化到数据库
- **配置管理** - 管理警报的各种配置选项
- **版本控制** - 支持警报配置的版本管理

### Slack 集成
- **消息发送** - 向 Slack 频道或用户发送警报消息
- **格式化** - 格式化警报消息为 Slack 友好的格式
- **错误处理** - 处理 Slack API 调用中的错误

## 技术特点

- **异步处理** - 支持异步警报执行，不阻塞主线程
- **容错机制** - 完善的错误处理和重试机制
- **性能优化** - 缓存机制减少数据库查询
- **可扩展性** - 模块化设计，易于添加新的警报类型

## 使用示例

### 创建警报
```ruby
alert = Motor::Alert.create!(
  name: '用户注册警报',
  query: query,
  to_emails: 'admin@example.com',
  preferences: { adapter: 'email' }
)
```

### 发送警报
```ruby
Motor::Alerts.send_alert(alert)
```

### 调度警报
```ruby
Motor::Alerts::Scheduler.schedule_alert(alert)
```

## 配置选项

### 邮件警报
- `to_emails` - 收件人邮箱列表
- `send_empty` - 是否发送空结果
- `subject` - 邮件主题

### Slack 警报
- `slack_conversation_ids` - Slack 对话 ID 列表
- `message_format` - 消息格式
- `webhook_url` - Webhook URL

## 依赖关系

- **Motor::Query** - 查询模块，用于执行警报查询
- **Motor::AlertsMailer** - 邮件发送器
- **Motor::Slack::Client** - Slack 客户端
- **ActiveJob** - 后台任务处理

## 注意事项

- 确保邮件服务器配置正确
- Slack 集成需要有效的 API 令牌
- 大量警报可能影响系统性能
- 建议设置适当的警报频率限制
