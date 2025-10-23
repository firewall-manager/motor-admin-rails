# frozen_string_literal: true

module Motor
  module ActiveRecordUtils
    # ActiveStorage Blob 补丁模块，为 ActiveStorage::Blob 添加关键字参数过滤
    module ActiveStorageBlobPatch
      # 允许的关键字参数列表
      KEYWORD_ARGS =
        %i[io filename content_type metadata service_name identify record].freeze

      # 上传后构建 Blob
      def build_after_upload(hash)
        super(**hash.with_indifferent_access.slice(*KEYWORD_ARGS).symbolize_keys)
      end

      # 展开后构建 Blob
      def build_after_unfurling(hash)
        super(**hash.with_indifferent_access.slice(*KEYWORD_ARGS).symbolize_keys)
      end

      # 上传后创建 Blob
      def create_after_upload!(hash)
        super(**hash.with_indifferent_access.slice(*KEYWORD_ARGS).symbolize_keys)
      end

      # 展开后创建 Blob
      def create_after_unfurling!(hash)
        super(**hash.with_indifferent_access.slice(*KEYWORD_ARGS).symbolize_keys)
      end

      # 创建并上传 Blob
      def create_and_upload!(hash)
        super(**hash.with_indifferent_access.slice(*KEYWORD_ARGS).symbolize_keys)
      end
    end
  end
end
