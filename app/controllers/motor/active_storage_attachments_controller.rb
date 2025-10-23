# frozen_string_literal: true

module Motor
  # ActiveStorage 附件控制器，处理文件上传和附件管理
  class ActiveStorageAttachmentsController < ApiBaseController
    # 包含 IO 参数包装模块
    include Motor::WrapIoParams

    # 在创建操作前包装 IO 参数
    before_action :wrap_io_params, only: :create

    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权附件资源，使用 ActiveStorage::Attachment 类，不作为父资源
    load_and_authorize_resource :attachment, class: 'ActiveStorage::Attachment', parent: false

    # 创建附件
    def create
      # 根据是否有 key 参数决定创建方式
      blob = if file_params[:key]
               # 如果有关键字，直接创建 Blob
               ActiveStorage::Blob.create!(file_params)
             else
               # 否则创建并上传 Blob
               ActiveStorage::Blob.create_and_upload!(file_params)
             end

      # 设置附件的 Blob 和关联记录
      @attachment.assign_attributes(blob: blob, record: record)
      # 如果没有关联记录，设置默认值
      @attachment.assign_attributes(record_type: '', record_id: 0) unless record

      if @attachment.save(validate: false)
        # 保存成功，渲染附件 JSON 响应
        render json: { data: Motor::ApiQuery::BuildJson.call(@attachment, params, current_ability) }
      else
        # 保存失败，返回错误响应
        render json: { errors: @attachment.errors }, status: :unprocessable_entity
      end
    end

    private

    # 获取关联记录
    def record
      @record ||=
        if @attachment.record
          # 如果附件已有关联记录，获取配置的模型
          record_pk = @attachment.record.class.primary_key

          Motor::Resources::FetchConfiguredModel.call(
            @attachment.record.class,
            cache_key: Motor::Resource.maximum(:updated_at)
          ).find_by(record_pk => @attachment.record[record_pk])
        else
          # 否则使用当前用户作为关联记录
          current_user
        end
    end

    # 获取文件参数
    def file_params
      # 提取文件相关参数
      attrs = params.require(:data).require(:file).permit(:io, :filename, :key,
                                                          :checksum, :byte_size,
                                                          :content_type).to_h.symbolize_keys

      # 如果没有 base64 数据，直接返回参数
      return attrs if params.dig(:data, :file, :base64).blank?

      # 如果有 base64 数据，解码并设置 IO
      attrs[:io] = StringIO.new(Base64.urlsafe_decode64(params[:data][:file][:base64]))

      attrs
    end

    # 允许的附件参数
    def attachment_params
      if params[:data].present?
        params.require(:data).except(:file).permit(:name, :record_type, :record_id)
      else
        {}
      end
    end
  end
end
