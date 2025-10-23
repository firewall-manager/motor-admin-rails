# frozen_string_literal: true

module Motor
  # 笔记通道，处理笔记相关的实时通信
  class NotesChannel < ::Motor::ApplicationCable::Channel
    # 订阅时开始监听指定房间的笔记更新
    def subscribed
      stream_from "motor:notes:#{params[:room]}"
    end
  end
end
