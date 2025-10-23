# frozen_string_literal: true

module Motor
  # Motor Admin Rails 引擎，负责应用初始化和配置
  class Admin < ::Rails::Engine
    # 自定义 HTML 配置
    config.custom_html = ''

    # 设置缓存格式版本，确保与 Rails 版本兼容
    ActiveSupport.cache_format_version = (Rails.version.to_f > 7.1) ? 7.1 : Rails.version.to_f

    # 在非开发模式下配置自动加载路径
    if !Motor.development? && Rails.env.development?
      # 移除默认的急切加载路径
      config.eager_load_paths.delete(File.expand_path('../../app/controllers', __dir__))
      config.eager_load_paths.delete(File.expand_path('../../app/controllers/concerns', __dir__))
      config.eager_load_paths.delete(File.expand_path('../../app/models', __dir__))

      # 添加一次性自动加载路径
      config.autoload_once_paths << File.expand_path('../../app/models', __dir__)
      config.autoload_once_paths << File.expand_path('../../app/controllers', __dir__)
      config.autoload_once_paths << File.expand_path('../../app/controllers/concerns', __dir__)
    end

    # 启动消息初始化器
    initializer 'motor.startup_message' do
      config.after_initialize do
        next unless Motor.server?

        # 重新加载路由
        Rails.application.reload_routes!

        # 检查是否已挂载并显示启动消息
        if Rails.application.routes.url_helpers.respond_to?(:motor_admin_path)
          url =
            begin
              Rails.application.routes.url_helpers.motor_admin_url
            rescue ArgumentError
              Rails.application.routes.url_helpers.motor_admin_path
            end

          puts
          puts "⚡ Motor::Admin is starting under #{url}"
        else
          puts
          puts '⚠️  Motor::Admin is not mounted.'
          puts 'Add the following line to your config/routes.rb:'
          puts
          puts "    mount Motor::Admin => '/admin'"
        end

        puts
      end
    end

    # 配置同步中间件初始化器
    initializer 'motor.configs.sync_middleware' do
      next if Motor::Configs::SYNC_ACCESS_KEY.blank?

      require 'motor/configs/sync_middleware'

      # 在 Rails::Rack::Logger 之后插入配置同步中间件
      Rails.application.config.middleware.insert_after(Rails::Rack::Logger, Motor::Configs::SyncMiddleware)
    end

    # 参数过滤初始化器
    initializer 'motor.filter_params' do
      # 添加 IO 参数过滤，防止敏感信息泄露
      Rails.application.config.filter_parameters += [/\Aio\z/]
    end

    # 警报调度器初始化器
    initializer 'motor.alerts.scheduler' do
      config.after_initialize do
        next unless Motor.server?
        next unless Rails.env.production?

        # 在生产环境中启动警报和提醒调度器
        Motor::Alerts::Scheduler::SCHEDULER_TASK.execute
        Motor::Notes::RemindersScheduler::SCHEDULER_TASK.execute
      end
    end

    # 基础认证初始化器
    initializer 'motor.basic_auth' do
      next if ENV['MOTOR_AUTH_PASSWORD'].blank?

      # 配置基础认证中间件
      config.middleware.use Rack::Auth::Basic do |username, password|
        # 使用安全比较验证用户名和密码
        ActiveSupport::SecurityUtils.secure_compare(
          ::Digest::SHA256.hexdigest(username),
          ::Digest::SHA256.hexdigest(ENV['MOTOR_AUTH_USERNAME'].to_s)
        ) &
          ActiveSupport::SecurityUtils.secure_compare(
            ::Digest::SHA256.hexdigest(password),
            ::Digest::SHA256.hexdigest(ENV['MOTOR_AUTH_PASSWORD'].to_s)
          )
      end
    end

    # Warden JWT 配置初始化器
    initializer 'warden.configure.dispatch_requests' do
      next unless defined?(Warden::JWTAuth)

      config.after_initialize do
        # 配置 Warden JWT 认证的请求分发
        Warden::JWTAuth.configure do |config|
          config.dispatch_requests += [
            ['POST', /\A#{Regexp.escape(Motor::Admin.routes.url_helpers.motor_api_auth_tokens_path)}\z/]
          ]
        end
      end
    end

    # ActionCable 连接类配置初始化器
    initializer 'action_cable.connection_class' do
      config.after_initialize do
        next if defined?(::ApplicationCable::Connection)
        next unless defined?(::ActionCable)

        # 设置 ActionCable 连接类
        ActionCable.server.config.connection_class = -> { Motor::ApplicationCable::Connection }
      end
    end

    # ActiveStorage 扩展初始化器
    initializer 'motor.active_storage.extensions' do
      config.after_initialize do
        next unless defined?(ActiveStorage::Engine)

        # 为 ActiveStorage 添加扩展功能
        ActiveSupport.on_load(:active_storage_attachment) do
          ActiveStorage::Attachment.include(Motor::ActiveRecordUtils::ActiveStorageLinksExtension)
        end

        ActiveSupport.on_load(:active_storage_blob) do
          ActiveStorage::Blob.singleton_class.prepend(Motor::ActiveRecordUtils::ActiveStorageBlobPatch)
        end

        # 直接包含扩展（备用方案）
        ActiveStorage::Attachment.include(Motor::ActiveRecordUtils::ActiveStorageLinksExtension)
        ActiveStorage::Blob.singleton_class.prepend(Motor::ActiveRecordUtils::ActiveStorageBlobPatch)
      end
    end

    # 升级检查初始化器
    initializer 'motor.upgrade' do
      ActiveSupport.on_load(:motor_query) do
        next unless Motor.server?

        # 检查是否需要安装
        unless Motor::Query.table_exists?
          puts
          puts '  => Run `rails g motor:install && rake db:migrate` in order to create Motor Admin configuration tables'
          puts
        end

        # 检查是否需要升级
        if !Motor::ApiConfig.table_exists? || !Motor::Note.table_exists?
          puts
          puts '  => Run `rails g motor:upgrade && rake db:migrate` ' \
               'to perform data migration and enable the latest features'
          puts
        end
      end
    end
  end
end
