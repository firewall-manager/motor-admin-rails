# frozen_string_literal: true

unless defined?(Motor::Audit)
  module Motor
    # 审计模型，继承自 Audited 的审计功能
    class Audit < Audited::Audit
      # 设置表名
      self.table_name = 'motor_audits'

      # Rails 7.2+ 版本设置抽象类
      if Rails.version.to_f >= 7.2
        superclass.abstract_class = true
      end

      # 根据 Rails 版本选择序列化方式
      if Rails.version.to_f >= 7.1
        serialize :audited_changes, coder: HashSerializer
      else
        serialize :audited_changes, HashSerializer
      end
    end
  end
end
