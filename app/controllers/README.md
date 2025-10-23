# Controllers 目录说明

本目录包含 Motor Admin 的所有控制器，提供 Web 界面和 API 接口功能。

## 文件结构

```
controllers/
├── concerns/
│   └── motor/
│       ├── current_ability.rb           # 当前权限能力模块
│       ├── current_user_method.rb       # 当前用户方法模块
│       ├── load_and_authorize_dynamic_resource.rb # 动态资源加载和授权
│       └── wrap_io_params.rb            # IO 参数包装模块
├── motor/
│   ├── application_controller.rb        # 应用控制器基类
│   ├── api_base_controller.rb           # API 控制器基类
│   ├── notes_controller.rb             # 笔记控制器
│   ├── alerts_controller.rb             # 警报控制器
│   ├── queries_controller.rb            # 查询控制器
│   ├── dashboards_controller.rb         # 仪表板控制器
│   ├── forms_controller.rb              # 表单控制器
│   ├── resources_controller.rb          # 资源控制器
│   ├── notifications_controller.rb      # 通知控制器
│   ├── sessions_controller.rb           # 会话控制器
│   └── ... (其他控制器)
└── README.md                           # 本说明文档
```

## 核心架构

### 基类控制器

#### ApplicationController
- **功能**: 提供 Web 界面的基础功能
- **包含模块**: CurrentUserMethod, CurrentAbility
- **用途**: 所有 Web 控制器的父类

#### ApiBaseController
- **功能**: 提供 API 接口的基础功能
- **包含模块**: CurrentUserMethod, CurrentAbility
- **特殊功能**: 
  - ActionText 内容渲染器设置
  - 异常处理和错误响应
  - 权限拒绝处理
- **用途**: 所有 API 控制器的父类

### 业务控制器

#### NotesController
- **功能**: 处理笔记的 CRUD 操作
- **主要方法**:
  - `index`: 获取笔记列表，支持分页和过滤
  - `show`: 显示单个笔记详情
  - `create`: 创建新笔记，触发提及通知
  - `update`: 更新笔记，触发提及通知
  - `destroy`: 软删除笔记，广播删除事件
- **实时通信**: 通过 WebSocket 广播笔记变更

#### AlertsController
- **功能**: 处理数据查询警报的配置和管理
- **主要方法**:
  - `index`: 获取警报列表
  - `show`: 显示警报详情
  - `create`: 创建新警报，验证名称唯一性
  - `update`: 更新警报配置
  - `destroy`: 删除警报
- **特殊处理**: 名称重复检查、间隔验证、配置同步

### 共享模块 (Concerns)

#### CurrentUserMethod
- **功能**: 提供当前用户获取方法
- **用途**: 统一用户身份获取逻辑

#### CurrentAbility
- **功能**: 提供权限能力检查
- **用途**: 集成 CanCanCan 权限系统

#### LoadAndAuthorizeDynamicResource
- **功能**: 动态加载和授权资源
- **用途**: 支持动态资源访问控制

#### WrapIoParams
- **功能**: 包装 IO 相关参数
- **用途**: 处理文件上传等 IO 操作

## 设计模式

### RESTful API 设计
- 遵循 REST 原则，提供标准的 CRUD 操作
- 统一的 JSON 响应格式
- 支持分页、过滤、排序等高级功能

### 权限控制
- 基于 CanCanCan 的权限系统
- 支持资源级别的访问控制
- 动态权限检查

### 实时通信
- 集成 ActionCable WebSocket 功能
- 支持实时数据更新和通知
- 广播机制实现多用户协作

### 异常处理
- 统一的错误响应格式
- 详细的错误日志记录
- 用户友好的错误信息

## 技术特点

- **模块化**: 通过 Concerns 实现代码复用
- **可扩展**: 易于添加新的控制器和功能
- **安全性**: 完善的权限控制和参数验证
- **实时性**: 支持 WebSocket 实时通信
- **兼容性**: 支持不同 Rails 版本的特性
