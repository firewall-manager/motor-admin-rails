# frozen_string_literal: true

module Motor
  module Configs
    # 从文件同步配置模块
    # 负责从YAML文件中读取配置并同步到数据库
    module SyncFromFile
      # 互斥锁，确保文件同步的线程安全
      MUTEXT = Mutex.new
      # 文件时间戳缓存存储
      FILE_TIMESTAMPS_STORE = ActiveSupport::Cache::MemoryStore.new(size: 1.megabyte)

      module_function

      # 从文件同步配置
      # @param with_exception [Boolean] 是否在文件不存在时抛出异常
      # @return [void]
      def call(with_exception: false)
        MUTEXT.synchronize do
          file = Pathname.new(Motor::Configs.file_path)

          file_timestamp =
            begin
              file.ctime
            rescue Errno::ENOENT
              raise if with_exception

              nil
            end

          next unless file_timestamp

          FILE_TIMESTAMPS_STORE.fetch(file_timestamp.to_s) do
            Motor::Configs::SyncFromHash.call(
              YAML.safe_load(file.read, permitted_classes: [Time, Date])
            )
          end
        end
      end
    end
  end
end
