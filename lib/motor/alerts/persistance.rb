# frozen_string_literal: true

module Motor
  module Alerts
    # 警报持久化模块，处理警报的创建、更新和验证
    module Persistance
      # 警报允许的属性列表
      ALERT_ATTRIBUTES = %i[
        query_id
        name
        description
        preferences
        is_enabled
        to_emails
      ].freeze

      # 名称已存在异常
      NameAlreadyExists = Class.new(StandardError)
      # 无效间隔异常
      InvalidInterval = Class.new(StandardError)

      # 标准化间隔的正则表达式
      NORMALIZE_INTERVAL_REGEXP = /\A(?:every\s+)?/i.freeze

      module_function

      # 从参数构建警报对象
      def build_from_params(params, current_user = nil)
        alert = assign_attributes(Alert.new, params)

        # 设置作者
        alert.author = current_user

        alert
      end

      # 从参数创建警报
      def create_from_params!(params, current_user = nil)
        # 检查名称是否已存在
        raise NameAlreadyExists if Alert.exists?(name: params[:name])

        alert = build_from_params(params, current_user)

        # 验证 Cron 表达式
        raise InvalidInterval unless alert.cron

        # 在事务中保存
        ApplicationRecord.transaction do
          alert.save!
        end

        alert
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 从参数更新警报
      def update_from_params!(alert, params, force_replace: false)
        # 保存标签 ID 用于比较
        tag_ids = alert.tags.ids

        alert = assign_attributes(alert, params)

        # 检查名称冲突
        raise NameAlreadyExists if !force_replace && name_already_exists?(alert)
        # 验证 Cron 表达式
        raise InvalidInterval unless alert.cron

        # 在事务中更新
        ApplicationRecord.transaction do
          # 如果需要强制替换，先归档同名警报
          archive_with_existing_name(alert) if force_replace

          alert.save!
        end

        # 如果标签发生变化且没有指定更新时间，则更新时间戳
        alert.touch if tags_changed?(tag_ids, alert) && params[:updated_at].blank?

        alert
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      # 检查标签是否发生变化
      def tags_changed?(previous_ids, alert)
        previous_ids.sort != alert.tags.reload.ids.sort
      end

      # 分配属性到警报对象
      def assign_attributes(alert, params)
        # 分配基本属性
        alert.assign_attributes(params.slice(*ALERT_ATTRIBUTES))
        # 标准化间隔格式
        alert.preferences[:interval] = normalize_interval(alert.preferences[:interval])
        # 设置更新时间（如果提供）
        alert.updated_at = [params[:updated_at], Time.current].min if params[:updated_at].present?

        # 分配标签
        Motor::Tags.assign_tags(alert, params[:tags])
      end

      # 归档同名警报
      def archive_with_existing_name(alert)
        Motor::Alert.where(['name = ? AND id != ?', alert.name, alert.id])
                    .update_all(deleted_at: Time.current)
      end

      # 标准化间隔格式
      def normalize_interval(interval)
        interval.to_s.gsub(NORMALIZE_INTERVAL_REGEXP, 'every ')
      end

      # 检查名称是否已存在
      def name_already_exists?(alert)
        if alert.new_record?
          # 新记录：检查是否有同名未删除的警报
          Alert.exists?(name: alert.name, deleted_at: nil)
        else
          # 更新记录：检查是否有其他同名未删除的警报
          Alert.exists?(['name = ? AND id != ? AND deleted_at IS NULL', alert.name, alert.id])
        end
      end
    end
  end
end
