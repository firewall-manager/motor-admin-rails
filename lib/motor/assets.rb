# frozen_string_literal: true

module Motor
  # 资源管理模块，处理静态资源的加载和管理
  module Assets
    # 无效路径异常
    InvalidPathError = Class.new(StandardError)

    # 资源文件路径
    ASSETS_PATH = Pathname.new(__dir__).join('../../ui/dist')
    # 清单文件路径
    MANIFEST_PATH = ASSETS_PATH.join('manifest.json')
    # 开发服务器 URL
    DEV_SERVER_URL = 'http://localhost:9090/'

    # 缓存存储（生产环境使用内存缓存，其他环境不使用缓存）
    CACHE_STORE =
      if Rails.env.production?
        ActiveSupport::Cache::MemoryStore.new(size: 5.megabytes)
      else
        ActiveSupport::Cache::NullStore.new
      end

    module_function

    # 获取资源清单
    def manifest
      CACHE_STORE.fetch('manifest') do
        JSON.parse(MANIFEST_PATH.read)
      end
    end

    # 获取图标列表
    def icons
      manifest.select do |k, v|
        # 过滤掉压缩文件、非图标文件和系统文件
        !k.ends_with?('.gz') && v.starts_with?('icons/') && v.exclude?('DS_Store')
      end.keys
    end

    # 获取资源路径
    def asset_path(path)
      Motor::Admin.routes.url_helpers.motor_asset_path(manifest[path])
    end

    # 加载资源文件
    def load_asset(filename, gzip: false)
      if Motor.development?
        # 开发环境从开发服务器加载
        load_from_dev_server(filename)
      else
        # 生产环境从磁盘加载
        load_from_disk(filename, gzip: gzip)
      end
    end

    # 从磁盘加载资源
    def load_from_disk(filename, gzip:)
      # 如果需要 GZIP 压缩，添加 .gz 扩展名
      filename += '.gz' if gzip

      # 安全检查：防止路径遍历攻击
      raise InvalidPathError if filename.include?('..')

      path = ASSETS_PATH.join(filename)

      # 确保路径在允许的目录内
      raise InvalidPathError unless path.to_s.starts_with?(ASSETS_PATH.to_s)

      path.read
    end

    # 从开发服务器加载资源
    def load_from_dev_server(filename)
      uri = URI(DEV_SERVER_URL + filename)

      Net::HTTP.get_response(uri).body
    end
  end
end
