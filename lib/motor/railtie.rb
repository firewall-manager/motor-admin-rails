# frozen_string_literal: true

module Motor
  # Rails 集成类，将 Motor Admin 集成到 Rails 应用中
  class Railtie < Rails::Railtie
    # 设置 Railtie 名称
    railtie_name :motor_admin

    # 注册 Rake 任务
    rake_tasks do
      # 加载所有 Motor 相关的 Rake 任务文件
      Dir[Motor::PATH.join('./motor/tasks/**/*.rake')].each { |f| load f }
    end
  end
end
