# frozen_string_literal: true

module Motor
  # 应用控制器基类，提供用户认证和权限控制功能
  class ApplicationController < ActionController::Base
    # 包含当前用户方法模块
    include Motor::CurrentUserMethod
    # 包含当前权限能力模块
    include Motor::CurrentAbility
  end
end
