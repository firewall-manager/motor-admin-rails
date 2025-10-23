# frozen_string_literal: true

module Motor
  # 发送警报控制器，处理警报的立即发送
  class SendAlertsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下
    wrap_parameters :data

    # 创建前构建警报对象
    before_action :build_alert, only: :create
    # 对创建操作进行授权
    authorize_resource :alert, only: :create

    # 立即发送警报
    def create
      # 发送警报
      Motor::Alerts.send_alert(@alert)

      # 返回成功状态
      head :ok
    end

    private

    # 构建警报对象
    def build_alert
      @alert = Motor::Alerts::Persistance.build_from_params(alert_params)
    end

    # 允许的警报参数
    def alert_params
      params.require(:data).permit(:query_id, :name, :to_emails, :description, preferences: {})
    end
  end
end
