# frozen_string_literal: true

module Motor
  # 图标控制器，处理图标资源的提供
  class IconsController < ApiBaseController
    # 跳过授权检查
    skip_authorization_check

    # 内存缓存存储
    CACHE_STORE = ActiveSupport::Cache::MemoryStore.new

    # 获取图标列表
    def index
      # 从缓存加载或重新生成图标数据
      data = CACHE_STORE.fetch('icons') do
        # 遍历所有图标文件
        Motor::Assets.icons.map do |icon|
          # 加载图标资源
          svg = Motor::Assets.load_asset(icon, gzip: !Motor.development?)
          # 在非开发环境下解压缩
          svg = ActiveSupport::Gzip.decompress(svg) unless Motor.development?

          # 返回图标名称和 SVG 内容
          [icon.split('/').last, svg]
        end
      end

      # 渲染图标数据的 JSON 响应
      render json: { data: data }
    end
  end
end
