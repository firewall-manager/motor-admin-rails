# frozen_string_literal: true

module Motor
  # 笔记标签控制器，处理笔记标签的管理
  class NoteTagsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权笔记标签资源
    load_and_authorize_resource :note_tag

    # 获取笔记标签列表
    def index
      # 渲染笔记标签数组的 JSON 响应
      render json: { data: @note_tags.to_a }
    end
  end
end
