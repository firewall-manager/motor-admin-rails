# frozen_string_literal: true

module Motor
  module Forms
    # 表单持久化模块
    # 负责处理表单的创建、更新和属性分配
    module Persistance
      # 名称已存在异常
      NameAlreadyExists = Class.new(StandardError)

      module_function

      # 从参数构建表单对象
      # @param params [Hash] 参数哈希
      # @param current_user [User, nil] 当前用户
      # @return [Form] 表单对象
      def build_from_params(params, current_user = nil)
        form = assign_attributes(Form.new, params)

        form.author = current_user

        form
      end

      # 从参数创建表单
      # @param params [Hash] 参数哈希
      # @param current_user [User, nil] 当前用户
      # @raise [NameAlreadyExists] 当名称已存在时
      # @return [Form] 创建的表单对象
      def create_from_params!(params, current_user = nil)
        raise NameAlreadyExists if Form.exists?(name: params[:name])

        form = build_from_params(params, current_user)

        ApplicationRecord.transaction do
          form.save!
        end

        form
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 从参数更新表单
      # @param form [Form] 表单对象
      # @param params [Hash] 参数哈希
      # @param force_replace [Boolean] 是否强制替换
      # @raise [NameAlreadyExists] 当名称已存在时
      # @return [Form] 更新后的表单对象
      def update_from_params!(form, params, force_replace: false)
        tag_ids = form.tags.ids

        form = assign_attributes(form, params)

        raise NameAlreadyExists if !force_replace && name_already_exists?(form)

        ApplicationRecord.transaction do
          archive_with_existing_name(form) if force_replace
          find_or_assign_api_config(form)

          form.save!
        end

        form.touch if tag_ids.sort != form.tags.reload.ids.sort && params[:updated_at].blank?

        form
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 为表单分配属性
      # @param form [Form] 表单对象
      # @param params [Hash] 参数哈希
      # @return [Form] 表单对象
      def assign_attributes(form, params)
        form.assign_attributes(params.slice(:name, :description, :api_path, :http_method, :preferences,
                                            :api_config_name))
        form.updated_at = [params[:updated_at], Time.current].min if params[:updated_at].present?

        find_or_assign_api_config(form)

        Motor::Tags.assign_tags(form, params[:tags])
      end

      # 查找或分配API配置
      # @param form [Form] 表单对象
      # @return [void]
      def find_or_assign_api_config(form)
        return if form.api_config.present?

        config = Motor::ApiConfig.find_by(url: [form.api_config_name, form.api_config_name.delete_suffix('/')])

        if config
          config.update!(deleted_at: nil)

          form.api_config_name = config.name
        else
          form.api_config = Motor::ApiConfig.new(url: form.api_config_name.delete_suffix('/')).tap do |c|
            c.name = c.url.sub(%r{\Ahttps?://}, '').delete_suffix('/')
          end
        end
      end

      # 归档具有相同名称的表单
      # @param form [Form] 表单对象
      # @return [void]
      def archive_with_existing_name(form)
        Motor::Form.where(['name = ? AND id != ?', form.name, form.id])
                   .update_all(deleted_at: Time.current)
      end

      # 检查名称是否已存在
      # @param form [Form] 表单对象
      # @return [Boolean] 名称是否已存在
      def name_already_exists?(form)
        if form.new_record?
          Motor::Form.exists?(['name = ? AND deleted_at IS NULL', form.name])
        else
          Motor::Form.exists?(['name = ? AND id != ? AND deleted_at IS NULL', form.name, form.id])
        end
      end
    end
  end
end
