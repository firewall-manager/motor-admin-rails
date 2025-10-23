# frozen_string_literal: true

module Motor
  # 提醒控制器，处理用户提醒的管理
  class RemindersController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权提醒资源
    load_and_authorize_resource :reminder

    # 创建提醒
    def create
      # 更新提醒的作者和接收者
      @reminder.update!(author: current_user, recipient: current_user)

      # 广播笔记更新
      broadcast_note_update(@reminder.record)

      # 渲染创建的提醒 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@reminder, params, current_ability) }
    end

    # 删除提醒
    def destroy
      # 删除提醒
      @reminder.destroy!

      # 广播笔记更新
      broadcast_note_update(@reminder.record)

      # 返回成功状态
      head :ok
    end

    private

    # 广播笔记更新事件
    def broadcast_note_update(note)
      # 通过 WebSocket 广播笔记更新
      Motor::NotesChannel.broadcast_to(
        note.values_at(:record_type, :record_id).join(':'),
        ['update', note.as_json(include: %i[author tags reminders])]
      )
    end

    # 允许的提醒参数
    def reminder_params
      params.require(:data).permit(:record_id, :record_type, :scheduled_at)
    end
  end
end
