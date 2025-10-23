# frozen_string_literal: true

module Motor
  # 笔记控制器，处理笔记的 CRUD 操作和实时通信
  class NotesController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权资源，只对指定操作生效
    load_and_authorize_resource :note, only: %i[index show update destroy]
    # 创建前构建笔记对象
    before_action :build_note, only: :create
    # 对创建操作进行授权
    authorize_resource :note, only: :create

    # 获取笔记列表
    def index
      # 调用 API 查询服务，获取活跃的笔记并按创建时间排序
      @notes = Motor::ApiQuery.call(@notes.active.order(created_at: :asc), params)

      # 渲染 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@notes, params, current_ability) }
    end

    # 显示单个笔记
    def show
      # 渲染单个笔记的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@note, params, current_ability) }
    end

    # 创建新笔记
    def create
      # 持久化笔记数据
      Motor::Notes::Persist.call(@note, current_user)
      # 异步处理笔记提及通知
      Motor::NotifyNoteMentionsJob.perform_later(@note, current_user)

      # 渲染创建的笔记 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@note, params, current_ability) }
    end

    # 更新笔记
    def update
      # 更新笔记属性
      @note.assign_attributes(note_params)

      # 持久化更新后的笔记
      Motor::Notes::Persist.call(@note, current_user)
      # 异步处理笔记提及通知
      Motor::NotifyNoteMentionsJob.perform_later(@note, current_user)

      # 渲染更新后的笔记 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@note, params, current_ability) }
    end

    # 删除笔记（软删除）
    def destroy
      # 设置删除时间戳
      @note.update!(deleted_at: Time.current)

      # 通过 WebSocket 广播删除事件
      Motor::NotesChannel.broadcast_to(
        @note.values_at(:record_type, :record_id).join(':'),
        ['remove', @note.as_json(only: %i[id body created_at updated_at])]
      )

      # 返回成功状态
      head :ok
    end

    private

    # 构建新笔记对象
    def build_note
      @note = Motor::Note.new(note_params.merge(author: current_user))
    end

    # 允许的参数
    def note_params
      params.require(:data).permit(:body, :record_id, :record_type)
    end
  end
end
