# frozen_string_literal: true

module Motor
  # 警报模块，处理警报的发送逻辑
  module Alerts
    module_function

    # 发送警报（根据配置选择发送方式）
    def send_alert(alert)
      if alert.preferences[:adapter] == 'slack'
        # 发送 Slack 警报
        send_slack_alert(alert)
      else
        # 发送邮件警报
        send_email_alert(alert)
      end
    end

    # 发送邮件警报
    def send_email_alert(alert)
      # 遍历所有收件人邮箱
      alert.to_emails.split(',').each do |email|
        if email.include?('@')
          # 直接发送邮件
          Motor::AlertsMailer.alert_email(alert, email: email).deliver_now!
        else
          # 从查询结果中获取邮箱地址
          send_query_email_alerts(alert, email.gsub(/[{}]/, ''))
        end
      end
    end

    # 从查询结果发送邮件警报
    def send_query_email_alerts(alert, column_name)
      # 运行查询获取结果
      result = Queries::RunQuery.call(alert.query)

      # 查找指定列名的索引
      column_index = result.columns.find_index { |c| c[:name] == column_name }

      # 获取该列的所有唯一邮箱地址
      emails = result.data.pluck(column_index).uniq

      # 为每个邮箱发送警报
      emails.each do |email|
        Motor::AlertsMailer.alert_email(alert, email: email).deliver_now!
      end
    end

    # 发送 Slack 警报
    def send_slack_alert(alert)
      # 加载 Slack 用户列表
      slack_users = Slack::Client.load_users(limit: Slack::ITEMS_LIMIT)['members']

      # 遍历所有 Slack 对话 ID
      alert.preferences[:slack_conversation_ids].each do |conversation_id|
        # 查找对应的用户
        user = slack_users.find { |u| u['id'] == conversation_id }

        # 发送 Slack 消息
        Motor::Alerts::SlackSender.call(alert, conversation_id, slack_user: user)
      end
    end
  end
end

require_relative './alerts/scheduler'
require_relative './alerts/scheduled_alerts_cache'
require_relative './alerts/persistance'
require_relative './alerts/slack_sender'
