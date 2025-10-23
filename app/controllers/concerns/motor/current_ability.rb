# frozen_string_literal: true

module Motor
  # 当前权限能力模块，提供权限检查功能
  module CurrentAbility
    # 获取当前用户的权限能力对象
    def current_ability
      @current_ability ||=
        if defined?(Motor::Ability)
          # 如果定义了 Motor::Ability，创建能力实例
          klass = Motor::Ability.dup.tap do |k|
            # 应用能力补丁
            k.prepend(Motor::CancanUtils::AbilityPatch)
          end

          # 准备初始化参数
          params = [current_user]
          # 如果初始化方法需要两个参数，添加 request 参数
          params << request if Motor::Ability.instance_method(:initialize).arity == 2

          # 创建能力实例
          klass.new(*params)
        else
          # 如果没有定义 Motor::Ability，使用默认的完全管理权限
          Motor::CancanUtils::CanManageAll.new
        end
    end
  end
end
