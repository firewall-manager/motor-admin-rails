# frozen_string_literal: true

module Motor
  # UI 控制器，处理管理界面的渲染
  class UiController < ApplicationController
    # 设置布局
    layout 'motor/application'

    # 定义辅助方法
    helper_method :current_user, :current_ability, :cache_keys, :custom_html

    # 设置国际化语言
    before_action :set_i18n_locale

    # 显示管理界面
    def index
      render_ui
    end

    # 显示管理界面
    def show
      render_ui
    end

    # 显示新建界面
    def new
      render_ui
    end

    private

    # 渲染 UI 界面
    def render_ui
      # 开发环境下重新加载模块
      Motor.reload! if Motor.development?

      # 从文件同步配置
      Motor::Configs::SyncFromFile.call

      # 渲染 show 模板
      render :show
    end

    # 获取自定义 HTML 内容
    def custom_html
      # 优先使用配置中的自定义 HTML
      Motor::Admin.config.custom_html.presence || begin
        # 从缓存中加载配置
        configs = Motor::Configs::LoadFromCache.load_configs(cache_key: cache_keys[:configs])

        # 查找自定义 HTML 配置
        configs.find { |c| c.key == 'ui.custom_html' }&.value
      end
    end

    # 设置国际化语言
    def set_i18n_locale
      # 从缓存中加载配置
      configs = Motor::Configs::LoadFromCache.load_configs(cache_key: cache_keys[:configs])

      # 设置语言，如果没有配置则使用默认语言
      I18n.locale = configs.find { |c| c.key == 'language' }&.value&.to_sym || I18n.locale
    end

    # 获取缓存键
    def cache_keys
      # 加载并缓存缓存键
      @cache_keys ||= Configs::LoadFromCache.load_cache_keys
    end
  end
end
