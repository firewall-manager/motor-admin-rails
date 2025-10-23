# frozen_string_literal: true

module Motor
  # 通知邮件器，处理用户通知的邮件发送
  class NotificationsMailer < ApplicationMailer
    # 发送提及通知邮件
    def notify_mention_email(notification)
      @notification = notification

      @note = notification.record

      # 构建邮件主题
      subject =
        "#{@note.author&.email || 'Anonymous'} mentioned you in " \
        "#{@note.record.class.model_name.human} ##{@note.record.id}"

      # 发送邮件
      mail(
        from: from_address,
        to: notification.recipient.email,
        subject: subject
      )
    end

    # 发送提醒通知邮件
    def notify_reminder_email(notification)
      @notification = notification

      @note = notification.record.record

      # 发送提醒邮件
      mail(
        from: from_address,
        to: notification.recipient.email,
        subject: "Reminder for #{@note.record.class.model_name.human} ##{@note.record.id}"
      )
    end
  end
end
