# Concerns 目录说明

本目录包含 Motor Admin 的共享模块（Concerns），提供可复用的功能组件。

## 文件结构

```
concerns/
├── motor/
│   ├── current_ability.rb           # 当前权限能力模块
│   ├── current_user_method.rb       # 当前用户方法模块
│   ├── load_and_authorize_dynamic_resource.rb # 动态资源加载和授权
│   └── wrap_io_params.rb            # IO 参数包装模块
└── README.md                       # 本说明文档
```

## 核心模块

### CurrentAbility 模块
- **功能**: 提供权限能力检查功能
- **主要方法**:
  - `current_ability`: 获取当前用户的权限能力对象
- **逻辑**:
  - 如果定义了 Motor::Ability，创建能力实例并应用补丁
  - 根据初始化方法的参数数量决定是否传递 request 参数
  - 如果没有定义 Motor::Ability，使用默认的完全管理权限
- **用途**: 统一权限检查逻辑，支持多种权限系统

### CurrentUserMethod 模块
- **功能**: 提供统一的用户获取功能
- **主要方法**:
  - `current_user`: 获取当前用户，支持多种认证方式
- **逻辑**:
  - 优先尝试获取管理员用户（current_admin）
  - 如果允许公开访问且没有管理员用户，返回公共用户
  - 最后尝试调用父类的 current_user 方法
- **用途**: 统一用户身份获取，支持多种认证系统

### LoadAndAuthorizeDynamicResource 模块
- **功能**: 处理动态资源的权限控制
- **主要方法**:
  - `resource_class`: 获取资源类，支持缓存和线程安全
  - `load_and_authorize_resource`: 加载和授权资源
  - `load_and_authorize_association`: 加载和授权关联资源
- **特性**:
  - 使用互斥锁确保线程安全
  - 支持动态资源类获取
  - 支持关联资源的权限控制
  - 自动处理资源未找到的情况
- **用途**: 为动态资源提供统一的权限控制机制

### WrapIoParams 模块
- **功能**: 处理文件上传等 IO 相关参数
- **主要方法**:
  - `wrap_io_params`: 递归包装 IO 参数，将字符串转换为 StringIO 对象
- **逻辑**:
  - 遍历参数哈希，查找 'io' 键
  - 将 io 参数的值转换为 StringIO 对象，使用 ISO-8859-1 编码
  - 递归处理嵌套的参数对象
- **用途**: 处理文件上传和 IO 操作相关的参数转换

## 设计模式

### 模块化设计
- **单一职责**: 每个模块专注于特定功能
- **可复用性**: 可以在多个控制器中复用
- **可扩展性**: 易于添加新功能模块

### 权限控制
- **统一接口**: 提供统一的权限检查接口
- **灵活配置**: 支持多种权限系统
- **动态授权**: 支持动态资源的权限控制

### 参数处理
- **类型转换**: 自动处理参数类型转换
- **递归处理**: 支持嵌套参数的处理
- **编码处理**: 处理不同编码的参数

## 使用方式

### 在控制器中包含模块
```ruby
class SomeController < ApiBaseController
  include Motor::CurrentUserMethod
  include Motor::CurrentAbility
  include Motor::LoadAndAuthorizeDynamicResource
  include Motor::WrapIoParams
end
```

### 权限检查
```ruby
# 检查用户权限
authorize! :read, @resource

# 获取当前用户
current_user

# 获取权限能力
current_ability
```

### 动态资源处理
```ruby
# 自动加载和授权资源
# 在控制器中自动处理资源加载和权限检查
```

## 技术特点

- **线程安全**: 使用互斥锁确保并发安全
- **缓存机制**: 支持资源类缓存，提高性能
- **错误处理**: 完善的错误处理和异常捕获
- **兼容性**: 支持不同版本的 Rails 和权限系统
- **可测试性**: 模块化设计便于单元测试
