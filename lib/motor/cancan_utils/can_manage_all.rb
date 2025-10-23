# frozen_string_literal: true

module Motor
  module CancanUtils
    # 超级管理员权限类
    # 提供对所有资源的完全管理权限，通常用于系统管理员
    class CanManageAll
      include CanCan::Ability
      prepend CancanUtils::AbilityPatch

      # 初始化超级管理员权限
      # 授予对所有资源的完全管理权限（创建、读取、更新、删除）
      # @param _ [Object] 用户对象（未使用，因为这是超级管理员权限）
      def initialize(_ = nil)
        can :manage, :all  # 允许对所有资源执行所有操作
      end
    end
  end
end
