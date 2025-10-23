# frozen_string_literal: true

module Motor
  module Dashboards
    # 仪表板持久化模块
    # 负责处理仪表板的创建、更新和属性分配
    module Persistance
      # 标题已存在异常
      TitleAlreadyExists = Class.new(StandardError)

      module_function

      # 从参数构建仪表板对象
      # @param params [Hash] 参数哈希
      # @param current_user [User, nil] 当前用户
      # @return [Dashboard] 仪表板对象
      def build_from_params(params, current_user = nil)
        dashboard = assign_attributes(Dashboard.new, params)

        dashboard.author = current_user

        dashboard
      end

      # 从参数创建仪表板
      # @param params [Hash] 参数哈希
      # @param current_user [User, nil] 当前用户
      # @raise [TitleAlreadyExists] 当标题已存在时
      # @return [Dashboard] 创建的仪表板对象
      def create_from_params!(params, current_user = nil)
        raise TitleAlreadyExists if Dashboard.exists?(title: params[:title])

        dashboard = build_from_params(params, current_user)

        ApplicationRecord.transaction do
          dashboard.save!
        end

        dashboard
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 从参数更新仪表板
      # @param dashboard [Dashboard] 仪表板对象
      # @param params [Hash] 参数哈希
      # @param force_replace [Boolean] 是否强制替换
      # @raise [TitleAlreadyExists] 当标题已存在时
      # @return [Dashboard] 更新后的仪表板对象
      def update_from_params!(dashboard, params, force_replace: false)
        tag_ids = dashboard.tags.ids

        dashboard = assign_attributes(dashboard, params)

        raise TitleAlreadyExists if !force_replace && title_already_exists?(dashboard)

        ApplicationRecord.transaction do
          archive_with_existing_name(dashboard) if force_replace

          dashboard.save!
        end

        dashboard.touch if tag_ids.sort != dashboard.tags.reload.ids.sort && params[:updated_at].blank?

        dashboard
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 为仪表板分配属性
      # @param dashboard [Dashboard] 仪表板对象
      # @param params [Hash] 参数哈希
      # @return [Dashboard] 仪表板对象
      def assign_attributes(dashboard, params)
        dashboard.assign_attributes(params.slice(:title, :description, :preferences))
        dashboard.updated_at = [params[:updated_at], Time.current].min if params[:updated_at].present?

        Motor::Tags.assign_tags(dashboard, params[:tags])
      end

      # 归档具有相同名称的仪表板
      # @param dashboard [Dashboard] 仪表板对象
      # @return [void]
      def archive_with_existing_name(dashboard)
        Motor::Dashboard.where(['title = ? AND id != ?', dashboard.title, dashboard.id])
                        .update_all(deleted_at: Time.current)
      end

      # 检查标题是否已存在
      # @param dashboard [Dashboard] 仪表板对象
      # @return [Boolean] 标题是否已存在
      def title_already_exists?(dashboard)
        if dashboard.new_record?
          Motor::Dashboard.exists?(title: dashboard.title, deleted_at: nil)
        else
          Motor::Dashboard.exists?(['title = ? AND id != ? AND deleted_at IS NULL', dashboard.title, dashboard.id])
        end
      end
    end
  end
end
