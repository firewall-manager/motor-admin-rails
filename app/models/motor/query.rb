# frozen_string_literal: true

module Motor
  # 查询模型，用于存储和管理 SQL 查询配置
  class Query < ::Motor::ApplicationRecord
    # 启用审计功能，记录变更历史
    audited

    # 关联到作者（多态关联，可选）
    belongs_to :author, polymorphic: true, optional: true

    # 关联到可标记标签中间表（多态关联）
    has_many :taggable_tags, as: :taggable, dependent: :destroy
    # 通过中间表关联到标签
    has_many :tags, through: :taggable_tags, class_name: 'Motor::Tag'
    # 关联到警报
    has_many :alerts, dependent: :destroy

    # 设置偏好设置属性的默认值
    attribute :preferences, default: -> { ActiveSupport::HashWithIndifferentAccess.new }

    # 根据 Rails 版本选择序列化方式
    if Rails.version.to_f >= 7.1
      serialize :preferences, coder: HashSerializer
    else
      serialize :preferences, HashSerializer
    end

    # 作用域：只返回未删除的查询
    scope :active, -> { where(deleted_at: nil) }

    # 执行查询并返回结果
    def result(variables_hash = {})
      # 运行查询获取结果
      result = Motor::Queries::RunQuery.call!(self, variables_hash: variables_hash)
      # 获取列名
      column_names = result.columns.pluck(:name)

      # 将数据转换为哈希数组格式
      result.data.map { |row| column_names.zip(row).to_h }
    end
    # 为 result 方法创建别名
    alias run result
  end
end

# 运行查询模型的加载钩子
ActiveSupport.run_load_hooks(:motor_query, Motor::Query)
