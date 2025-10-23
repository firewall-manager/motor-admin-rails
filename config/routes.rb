# frozen_string_literal: true

# Motor Admin 路由配置
# 定义所有 API 和 UI 路由
Motor::Admin.routes.draw do
  # Motor 命名空间，路径为空（直接挂载到根路径）
  namespace :motor, path: '' do
    # WebSocket 连接路由（如果 ActionCable 可用）
    mount ActionCable.server => '/cable', as: :cable if defined?(ActionCable)

    # API 路由作用域
    scope 'api', as: :api do
      # 查询执行相关路由
      resources :run_queries, only: %i[show create]  # 运行查询：查看和创建
      resources :send_alerts, only: %i[create]      # 发送警报：创建
      resources :auth_tokens, only: %i[create]      # 认证令牌：创建

      # 核心资源管理路由
      resources :queries, only: %i[index show create update destroy]        # 查询管理：完整 CRUD
      resources :tags, only: %i[index]                                      # 标签：列表
      resources :configs, only: %i[index create]                           # 配置：列表和创建
      resources :resources, only: %i[index create]                           # 资源：列表和创建

      # 资源相关路由
      resources :resource_methods, only: %i[show], param: 'resource'        # 资源方法：查看
      resources :resource_default_queries, only: %i[show], param: 'resource' # 资源默认查询：查看
      resources :schema, only: %i[index show], param: 'resource'             # 数据模式：列表和查看

      # 仪表板和表单管理
      resources :dashboards, only: %i[index show create update destroy]      # 仪表板：完整 CRUD
      resources :forms, only: %i[index show create update destroy]          # 表单：完整 CRUD

      # API 请求执行路由
      resource :run_api_request, only: %i[show create]      # API 请求执行：查看和创建
      resource :run_graphql_request, only: %i[create]       # GraphQL 请求执行：创建

      # 外部集成路由
      resources :api_configs, only: %i[index create destroy] # API 配置：列表、创建、删除
      resources :slack_conversations, only: %i[index]        # Slack 对话：列表

      # 用户交互路由
      resources :notes, only: %i[index show create update destroy]          # 笔记：完整 CRUD
      resources :note_tags, only: %i[index]                                  # 笔记标签：列表
      resources :users_for_autocomplete, only: %i[index]                    # 用户自动完成：列表
      resources :notifications, only: %i[index update]                      # 通知：列表和更新
      resources :reminders, only: %i[create destroy]                        # 提醒：创建和删除
      resources :alerts, only: %i[index show create update destroy]        # 警报：完整 CRUD

      # 辅助功能路由
      resources :icons, only: %i[index]                                     # 图标：列表
      resources :audits, only: %i[index]                                    # 审计日志：列表
      resource :session, only: %i[show destroy]                            # 会话：查看和销毁

      # 文件上传路由
      resources :active_storage_attachments, only: %i[create], path: 'data/active_storage__attachments' # 文件附件：创建

      # 动态数据资源路由
      resources :resources, path: '/data/:resource',
                            only: %i[index show update create destroy],
                            controller: 'data',
                            constraints: { id: %r{[^/]+} } do
        # 自定义方法执行
        put '/:method', to: 'data#execute'
        # 关联数据路由
        resources :association, path: '/:association',
                                only: %i[index create],
                                controller: 'data'
      end
    end

    # 静态资源路由
    resources :assets, param: 'filename',
                       only: :show,
                       format: false,
                       constraints: { filename: /.+/ }

    # 主页面路由
    get '/', to: 'ui#show'

    # UI 路由作用域
    scope as: :ui do
      # 数据页面路由（支持路径参数）
      get '/data(/*path)', to: 'ui#index', as: :data

      # UI 页面路由（使用 ui 控制器）
      with_options controller: 'ui' do
        resources :notifications, only: %i[index]    # 通知页面：列表
        resources :reports, only: %i[index show]     # 报告页面：列表和查看
        resources :queries, only: %i[index show new] # 查询页面：列表、查看、新建
        resources :dashboards, only: %i[index show new] # 仪表板页面：列表、查看、新建
        resources :alerts, only: %i[index show new]   # 警报页面：列表、查看、新建
        resources :forms, only: %i[index show new]   # 表单页面：列表、查看、新建
      end
    end
  end
end
