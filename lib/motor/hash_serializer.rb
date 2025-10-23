# frozen_string_literal: true

module Motor
  # 哈希序列化器，用于序列化和反序列化哈希数据
  class HashSerializer
    # 将哈希转换为 JSON 字符串
    def self.dump(hash)
      hash.to_json
    end

    # 将 JSON 字符串或哈希转换为带符号键的哈希
    def self.load(hash)
      return hash unless hash

      # 如果是字符串，解析为 JSON
      hash = JSON.parse(hash.presence || '{}') if hash.is_a?(String)

      if hash.is_a?(Hash)
        # 转换为带符号键的哈希
        hash.with_indifferent_access
      else
        # 处理特殊情况：false 值或空值
        hash.is_a?(FalseClass) ? hash : hash || {}
      end
    end
  end
end
