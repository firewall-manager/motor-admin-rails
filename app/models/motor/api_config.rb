# frozen_string_literal: true

module Motor
  # API 配置模型，存储外部 API 连接配置
  class ApiConfig < ::Motor::ApplicationRecord
    # 如果定义了加密配置，则加密凭据字段
    encrypts :credentials if defined?(::Motor::EncryptedConfig)

    # 设置默认属性值
    attribute :preferences, default: -> { ActiveSupport::HashWithIndifferentAccess.new }
    attribute :credentials, default: -> { ActiveSupport::HashWithIndifferentAccess.new }

    # 根据 Rails 版本选择序列化方式
    if Rails.version.to_f >= 7.1
      serialize :credentials, coder: Motor::HashSerializer
      serialize :preferences, coder: Motor::HashSerializer
    else
      serialize :credentials, Motor::HashSerializer
      serialize :preferences, Motor::HashSerializer
    end

    # 关联到表单（一对一关系）
    has_one :form, dependent: nil, foreign_key: :api_config_name, primary_key: :name, inverse_of: :api_config

    # 活跃配置范围（未删除的）
    scope :active, -> { where(deleted_at: nil) }

    # 获取请求头信息
    def headers
      # 从凭据中提取头部信息并转换为哈希格式
      credentials.fetch(:headers, []).each_with_object({}) do |item, acc|
        acc[item[:key]] = item[:value]
      end
    end
  end
end
