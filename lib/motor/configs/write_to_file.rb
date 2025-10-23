# frozen_string_literal: true

module Motor
  module Configs
    # 写入文件模块
    # 负责将配置数据写入到YAML文件中
    module WriteToFile
      # 线程池，用于异步写入文件
      THREAD_POOL = Concurrent::FixedThreadPool.new(1)

      module_function

      # 异步写入配置到文件
      # @return [void]
      def call
        return if Rails.env.test?
        return if THREAD_POOL.queue_length.positive?

        THREAD_POOL.post do
          ActiveRecord::Base.logger.silence do
            write_with_lock
          end
        rescue StandardError => e
          Rails.logger.error(e)
        end
      end

      # 使用文件锁写入配置
      # @return [void]
      def write_with_lock
        File.open(Motor::Configs.file_path, 'w') do |file|
          file.flock(File::LOCK_EX)

          YAML.dump(Motor::Configs::BuildConfigsHash.call, file)

          file.flock(File::LOCK_UN)

          file
        end.close
      end
    end
  end
end
