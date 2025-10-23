# Channels 目录说明

本目录包含 Motor Admin 的 WebSocket 通道实现，用于处理实时通信功能。

## 文件结构

```
channels/
├── motor/
│   ├── application_cable/
│   │   ├── channel.rb          # 通道基类
│   │   └── connection.rb        # 连接处理类
│   ├── notes_channel.rb        # 笔记实时通信通道
│   └── notifications_channel.rb # 通知实时通信通道
└── README.md                   # 本说明文档
```

## 核心功能

### ApplicationCable 模块

#### Channel 类
- **功能**: 提供通道基类，兼容 ActionCable 和虚拟实现
- **逻辑**: 根据 ActionCable 是否可用选择不同的基类
- **用途**: 为所有通道提供统一的基础功能

#### Connection 类
- **功能**: 处理 WebSocket 连接和用户认证
- **逻辑**: 
  - 通过 `identified_by :current_user` 标识连接
  - 在 `connect` 方法中设置当前用户
  - 支持多种认证方式（admin_user, admin, user）
- **用途**: 确保只有认证用户才能建立 WebSocket 连接

### 业务通道

#### NotesChannel
- **功能**: 处理笔记相关的实时通信
- **逻辑**: 订阅时监听指定房间的笔记更新
- **用途**: 实现笔记的实时协作和更新通知

#### NotificationsChannel
- **功能**: 处理用户通知的实时推送
- **逻辑**: 订阅时监听当前用户的通知流
- **用途**: 实现通知的实时推送功能

## 使用方式

1. **连接建立**: 客户端通过 WebSocket 连接到服务器
2. **用户认证**: 连接时验证用户身份
3. **通道订阅**: 客户端订阅特定的通道（笔记或通知）
4. **实时通信**: 服务器向订阅的客户端推送实时更新

## 技术特点

- **兼容性**: 支持 ActionCable 和虚拟实现，确保在不同环境下正常工作
- **认证**: 集成 Warden 认证系统，支持多种认证方式
- **实时性**: 基于 WebSocket 协议，提供低延迟的实时通信
- **扩展性**: 模块化设计，易于添加新的通道类型
