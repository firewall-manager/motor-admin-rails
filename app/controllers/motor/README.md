# Motor 控制器目录说明

本目录包含 Motor Admin 的所有业务控制器，提供完整的 API 接口和 Web 界面功能。

## 文件结构

```
motor/
├── application_controller.rb        # 应用控制器基类
├── api_base_controller.rb           # API 控制器基类
├── ui_controller.rb                 # UI 界面控制器
├── sessions_controller.rb           # 会话管理控制器
├── data_controller.rb               # 动态数据资源控制器
├── schema_controller.rb             # 数据模式控制器
├── notes_controller.rb              # 笔记控制器
├── alerts_controller.rb             # 警报控制器
├── queries_controller.rb             # 查询控制器
├── dashboards_controller.rb         # 仪表板控制器
├── forms_controller.rb              # 表单控制器
├── resources_controller.rb          # 资源配置控制器
├── notifications_controller.rb      # 通知控制器
├── reminders_controller.rb          # 提醒控制器
├── tags_controller.rb                # 标签控制器
├── audits_controller.rb              # 审计控制器
├── api_configs_controller.rb        # API 配置控制器
├── configs_controller.rb            # 系统配置控制器
├── run_queries_controller.rb         # 查询执行控制器
└── ... (其他控制器)
└── README.md                        # 本说明文档
```

## 控制器分类

### 基础控制器

#### ApplicationController
- **功能**: Web 界面的基础控制器
- **特性**: 包含用户认证和权限控制模块
- **用途**: 所有 Web 控制器的父类

#### ApiBaseController
- **功能**: API 接口的基础控制器
- **特性**: 
  - 包含用户认证和权限控制
  - ActionText 内容渲染器设置
  - 统一的异常处理
  - 权限拒绝处理
- **用途**: 所有 API 控制器的父类

#### UiController
- **功能**: 管理界面的渲染控制器
- **特性**:
  - 自定义布局和 HTML 支持
  - 国际化语言设置
  - 开发环境模块重载
  - 配置同步
- **用途**: 提供管理界面的 Web 页面

### 会话和认证

#### SessionsController
- **功能**: 用户会话管理
- **特性**:
  - 会话信息显示
  - 会话销毁（登出）
  - Cookie 管理
- **用途**: 处理用户登录状态

### 数据管理

#### DataController
- **功能**: 动态数据资源的 CRUD 操作
- **特性**:
  - 支持 CSV 导出
  - 动态资源加载和授权
  - 软删除和归档支持
  - 资源方法执行
- **用途**: 处理任意数据模型的增删改查

#### SchemaController
- **功能**: 数据模式信息获取
- **特性**:
  - 完整模式信息
  - 特定资源模式
  - 权限控制
- **用途**: 为前端提供数据结构信息

### 业务功能

#### NotesController
- **功能**: 笔记的 CRUD 操作
- **特性**:
  - 实时通信（WebSocket）
  - 提及通知
  - 标签支持
- **用途**: 协作笔记功能

#### AlertsController
- **功能**: 数据查询警报管理
- **特性**:
  - 名称唯一性检查
  - 间隔验证
  - 配置同步
- **用途**: 数据监控和异常通知

#### QueriesController
- **功能**: SQL 查询管理
- **特性**:
  - 查询配置
  - API 配置关联
  - 名称唯一性检查
- **用途**: 自定义 SQL 查询功能

#### DashboardsController
- **功能**: 可视化仪表板管理
- **特性**:
  - 布局配置
  - 查询关联
  - 标题唯一性检查
- **用途**: 数据可视化功能

#### FormsController
- **功能**: 动态表单管理
- **特性**:
  - 表单配置
  - API 路径设置
  - HTTP 方法配置
- **用途**: 动态表单生成功能

### 配置管理

#### ResourcesController
- **功能**: 数据资源配置
- **特性**:
  - 资源配置持久化
  - 配置文件写入
- **用途**: 管理数据资源的显示和访问配置

#### ApiConfigsController
- **功能**: 外部 API 连接配置
- **特性**:
  - API 连接设置
  - 凭据管理
  - 配置同步
- **用途**: 管理外部 API 集成

#### ConfigsController
- **功能**: 系统配置管理
- **特性**:
  - 配置项管理
  - 配置文件同步
- **用途**: 系统级别的配置管理

### 执行和运行

#### RunQueriesController
- **功能**: SQL 查询执行
- **特性**:
  - 查询执行
  - 变量支持
  - 过滤和限制
  - 嵌套查询权限检查
- **用途**: 执行和返回查询结果

### 通知和提醒

#### NotificationsController
- **功能**: 用户通知管理
- **特性**:
  - 通知列表
  - 状态更新
  - 实时广播
- **用途**: 用户通知系统

#### RemindersController
- **功能**: 提醒管理
- **特性**:
  - 提醒创建
  - 提醒删除
  - 实时广播
- **用途**: 定时提醒功能

### 辅助功能

#### TagsController
- **功能**: 标签管理
- **特性**:
  - 标签列表
- **用途**: 标签系统支持

#### AuditsController
- **功能**: 审计日志查看
- **特性**:
  - 审计记录查询
  - 分页和过滤
- **用途**: 系统审计功能

## 设计模式

### RESTful API 设计
- **标准操作**: 遵循 REST 原则的 CRUD 操作
- **统一响应**: 标准化的 JSON 响应格式
- **错误处理**: 统一的错误响应机制

### 权限控制
- **资源级权限**: 基于 CanCanCan 的权限系统
- **动态授权**: 支持动态资源的权限控制
- **用户认证**: 多种认证方式支持

### 实时通信
- **WebSocket 支持**: 集成 ActionCable 实时通信
- **广播机制**: 支持多用户实时更新
- **事件驱动**: 基于事件的实时通知

### 配置管理
- **动态配置**: 支持运行时配置更新
- **文件同步**: 配置文件的自动同步
- **缓存机制**: 配置缓存提高性能

## 技术特点

- **模块化**: 清晰的控制器职责分离
- **可扩展**: 易于添加新的控制器和功能
- **高性能**: 优化的查询和缓存机制
- **安全性**: 完善的权限控制和参数验证
- **实时性**: 支持 WebSocket 实时通信
- **兼容性**: 支持不同 Rails 版本的特性
