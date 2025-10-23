# frozen_string_literal: true

module Motor
  # 资源文件控制器，处理静态资源文件的提供
  class AssetsController < ActionController::Metal
    # 内存缓存存储
    CACHE_STORE = ActiveSupport::Cache::MemoryStore.new

    # 支持 GZIP 压缩的文件类型
    GZIP_TYPES = [
      'application/javascript',
      'text/css',
      'image/svg+xml'
    ].freeze

    # 文件扩展名到 MIME 类型的映射
    MIME_TYPES = {
      '.js' => 'application/javascript',
      '.css' => 'text/css',
      '.svg' => 'image/svg+xml',
      '.png' => 'image/png',
      '.woff2' => 'font/woff2'
    }.freeze

    # 提供资源文件
    def show
      filename = params[:filename]

      # 检查文件是否存在于资源清单中
      return [404, {}, ''] unless Motor::Assets.manifest.value?(filename)

      # 设置响应头
      assign_headers(filename)

      # 从缓存加载或重新生成资源文件
      self.response_body = CACHE_STORE.fetch(filename) do
        Motor::Assets.load_asset(filename, gzip: headers['Content-Encoding'] == 'gzip')
      end
    end

    private

    # 设置响应头
    def assign_headers(filename)
      # 根据文件扩展名确定内容类型
      content_type = MIME_TYPES[File.extname(filename)]

      # 设置内容类型
      headers['Content-Type'] = content_type
      # 在非开发环境下对特定类型启用 GZIP 压缩
      headers['Content-Encoding'] = 'gzip' if !Motor.development? && GZIP_TYPES.include?(content_type)
      # 设置长期缓存
      headers['Cache-Control'] = 'max-age=31536000'
    end
  end
end
