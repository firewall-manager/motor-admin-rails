# frozen_string_literal: true

module Motor
  # 应用记录基类，所有 Motor 模型的父类
  class ApplicationRecord < ActiveRecord::Base
    # 设置为抽象类，不会直接实例化
    self.abstract_class = true
    # 设置表名前缀为 'motor_'
    self.table_name_prefix = 'motor_'

    # 重写 audited 方法，确保使用 Motor::Audit 作为审计类
    def self.audited(*args)
      # 保存当前的审计类
      default_class = Audited.audit_class

      # 临时设置为 Motor::Audit
      Audited.audit_class = 'Motor::Audit'

      # 调用父类方法
      super
    ensure
      # 确保恢复原来的审计类
      Audited.audit_class = default_class
    end
  end
end
