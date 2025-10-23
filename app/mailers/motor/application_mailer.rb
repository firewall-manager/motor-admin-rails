# frozen_string_literal: true

module Motor
  # 应用邮件器基类，提供邮件发送的基础功能
  class ApplicationMailer < ActionMailer::Base
    # 设置邮件布局
    layout 'motor/mailer'

    private

    # 获取发送者邮箱地址
    def from_address
      # 按优先级获取发送者地址
      from = ENV['MOTOR_ALERTS_FROM_ADDRESS'].presence || ENV['MOTOR_EMAIL_ADDRESS'].presence

      # 尝试从应用邮件器默认设置获取
      from ||= application_mailer_default_from
      # 尝试从邮件器配置获取
      from ||= mailer_config_from_address
      # 尝试从 HOST 环境变量构建
      from ||= "reports@#{ENV['HOST'].delete_prefix('www.')}" if ENV['HOST'].present?

      # 开发环境使用默认地址
      from ||= 'reports@example.com' if Rails.env.development?

      from
    end

    # 获取应用邮件器默认发送者地址
    def application_mailer_default_from
      # 如果应用邮件器未定义或使用示例地址，返回 nil
      return if !defined?(::ApplicationMailer) || ::ApplicationMailer.default[:from].to_s.include?('example.com')

      # 返回应用邮件器的默认发送者地址
      ::ApplicationMailer.default[:from].presence
    end

    # 从邮件器配置获取发送者地址
    def mailer_config_from_address
      # 如果默认 URL 选项的主机为空，返回 nil
      return if Rails.application.config.action_mailer.default_url_options&.dig(:host).blank?

      # 基于配置的主机构建发送者地址
      "reports@#{Rails.application.config.action_mailer.default_url_options[:host].delete_prefix('www.')}"
    end
  end
end
