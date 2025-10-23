# frozen_string_literal: true

module Motor
  # 标签控制器，处理标签的管理
  class TagsController < ApiBaseController
    # 加载和授权标签资源
    load_and_authorize_resource :tag

    # 获取标签列表
    def index
      # 渲染标签数组的 JSON 响应
      render json: { data: @tags.to_a }
    end
  end
end
