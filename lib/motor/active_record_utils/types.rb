# frozen_string_literal: true

module Motor
  module ActiveRecordUtils
    # 类型模块，处理数据库类型的映射和转换
    module Types
      # 互斥锁，确保线程安全
      MUTEX = Mutex.new
      # 默认类型
      DEFAULT_TYPE = 'string'

      # 统一类型映射表
      UNIFIED_TYPES = {
        'smallint' => 'integer',
        'int' => 'integer',
        'int4' => 'integer',
        'int8' => 'integer',
        'int16' => 'integer',
        'bigint' => 'integer',
        'numeric' => 'float',
        'decimal' => 'float',
        'float4' => 'float',
        'bpchar' => 'string',
        'float8' => 'float',
        'float16' => 'float',
        'text' => 'string',
        'citext' => 'string',
        'jsonb' => 'json',
        'bool' => 'boolean',
        'timestamp' => 'datetime',
        'timestamptz' => 'datetime'
      }.freeze

      module_function

      # 获取所有类型映射
      def all
        @all || MUTEX.synchronize do
          @all ||= build_types_hash
        end
      end

      # 根据名称查找类型类
      def find_class_for_name(name)
        all.invert[name.to_s]
      end

      # 根据类型查找名称
      def find_name_for_type(type)
        # 尝试从子类型获取名称
        name   = all[type.subtype.class.to_s] if type.respond_to?(:subtype)
        # 否则从类型类获取名称
        name ||= all[type.class.to_s]

        # 返回统一类型或原始名称
        return UNIFIED_TYPES.fetch(name, name) if name

        nil
      end

      # 构建类型哈希
      def build_types_hash
        # 选择连接类
        connection_class = defined?(::ResourceRecord) ? ::ResourceRecord : ActiveRecord::Base

        # 获取类型映射
        type_map = connection_class.connection.send(:type_map)

        # 构建类型哈希
        type_map.instance_variable_get(:@mapping).map do |name, type|
          next unless name.is_a?(String)

          [type.call.class.to_s, name]
        end.compact.to_h
      end
    end
  end
end
