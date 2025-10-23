# frozen_string_literal: true

module Motor
  module ActiveRecordUtils
    # ActiveStorage 链接扩展模块，为 ActiveStorage::Attachment 添加路径方法
    module ActiveStorageLinksExtension
      # 获取 Blob 的路径
      def path
        Rails.application.routes.url_helpers.rails_blob_path(self, only_path: true)
      end
    end
  end
end
