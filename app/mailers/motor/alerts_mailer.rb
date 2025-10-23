# frozen_string_literal: true

module Motor
  # 警报邮件器，处理数据查询警报的邮件发送
  class AlertsMailer < ApplicationMailer
    # 发送者地址未设置异常
    SenderAddressNotSet = Class.new(StandardError)
    # 发送者地址未设置错误消息
    SENDER_NOT_SET_ERROR_MESSAGE =
      'Please specify your sender address via MOTOR_ALERTS_FROM_ADDRESS environment variable'

    # 发送警报邮件
    def alert_email(alert, email: nil)
      @alert = alert
      # 运行查询获取结果
      @query_result = Queries::RunQuery.call(alert.query,
                                             variables_hash: { current_user_email: email })

      # 如果查询结果为空且不允许发送空结果，则返回
      return if @alert.preferences[:send_empty].blank? && @query_result.data.blank?

      # 分配附件
      assign_attachment(@alert, @query_result)

      # 检查发送者地址是否设置
      raise SenderAddressNotSet, SENDER_NOT_SET_ERROR_MESSAGE unless from_address

      # 发送邮件
      mail(
        from: from_address,
        to: email || alert.to_emails,
        subject: alert.name.presence || @alert.query.name
      )
    end

    private

    # 分配 CSV 附件
    def assign_attachment(alert, query_result)
      attachments["#{alert.name.presence || 'data'}.csv"] = generate_csv(query_result)
    end

    # 生成 CSV 数据
    def generate_csv(query_result)
      # 构建 CSV 行数据：列名 + 数据行
      rows = [query_result.columns.pluck(:name)] + query_result.data

      # 转换为 CSV 格式
      rows.map(&:to_csv).join
    end
  end
end
