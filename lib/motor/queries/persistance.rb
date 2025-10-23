# frozen_string_literal: true

module Motor
  module Queries
    # 查询持久化模块
    # 负责处理查询的创建、更新和属性分配
    module Persistance
      # 名称已存在异常
      NameAlreadyExists = Class.new(StandardError)

      module_function

      # 从参数构建查询对象
      # @param params [Hash] 参数哈希
      # @param current_user [User, nil] 当前用户
      # @return [Query] 查询对象
      def build_from_params(params, current_user = nil)
        query = assign_attributes(Query.new, params)

        query.author = current_user

        query
      end

      # 从参数创建查询
      # @param params [Hash] 参数哈希
      # @param current_user [User, nil] 当前用户
      # @raise [NameAlreadyExists] 当名称已存在时
      # @return [Query] 创建的查询对象
      def create_from_params!(params, current_user = nil)
        raise NameAlreadyExists if Query.exists?(name: params[:name])

        query = build_from_params(params, current_user)

        ApplicationRecord.transaction do
          query.save!
        end

        query
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 从参数更新查询
      # @param query [Query] 查询对象
      # @param params [Hash] 参数哈希
      # @param force_replace [Boolean] 是否强制替换
      # @raise [NameAlreadyExists] 当名称已存在时
      # @return [Query] 更新后的查询对象
      def update_from_params!(query, params, force_replace: false)
        tag_ids = query.tags.ids

        query = assign_attributes(query, params)

        raise NameAlreadyExists if !force_replace && name_already_exists?(query)

        ApplicationRecord.transaction do
          archive_with_existing_name(query) if force_replace
          assign_or_create_api_config!(query)

          query.save!
        end

        query.touch if tag_ids.sort != query.tags.reload.ids.sort && params[:updated_at].blank?

        query
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 为查询分配属性
      # @param query [Query] 查询对象
      # @param params [Hash] 参数哈希
      # @return [Query] 查询对象
      def assign_attributes(query, params)
        query.assign_attributes(params.slice(:name, :description, :sql_body, :preferences))
        query.updated_at = [params[:updated_at], Time.current].min if params[:updated_at].present?

        Motor::Tags.assign_tags(query, params[:tags])
      end

      # 归档具有相同名称的查询
      # @param query [Query] 查询对象
      # @return [void]
      def archive_with_existing_name(query)
        Motor::Query.where(['name = ? AND id != ?', query.name, query.id])
                    .update_all(deleted_at: Time.current)
      end

      # 分配或创建API配置
      # @param query [Query] 查询对象
      # @return [void]
      def assign_or_create_api_config!(query)
        api_config_name = query.preferences[:api_config_name]

        return if api_config_name.blank?
        return if Motor::ApiConfig.find_by(name: api_config_name)

        config = Motor::ApiConfig.find_by(url: [api_config_name, api_config_name.delete_suffix('/')])

        config&.update!(deleted_at: nil)

        config ||= Motor::ApiConfig.create!(name: api_config_name.sub(%r{\Ahttps?://}, '').delete_suffix('/'),
                                            url: api_config_name.delete_suffix('/'))

        query.preferences[:api_config_name] = config.name
      end

      # 检查名称是否已存在
      # @param query [Query] 查询对象
      # @return [Boolean] 名称是否已存在
      def name_already_exists?(query)
        if query.new_record?
          Query.exists?(name: query.name, deleted_at: nil)
        else
          Query.exists?(['name = ? AND id != ? AND deleted_at IS NULL', query.name, query.id])
        end
      end
    end
  end
end
