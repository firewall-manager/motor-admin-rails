# frozen_string_literal: true

# 尝试加载 ActiveRecord 连接适配器的去重模块
begin
  require 'active_record/connection_adapters/deduplicable'
rescue LoadError
  nil
end

# 为 ActiveRecord::ConnectionAdapters::Column 添加数组支持
ActiveRecord::ConnectionAdapters::Column.class_eval do
  # 检查列是否为数组类型
  def array
    false
  end
  # 别名方法
  alias_method :array?, :array
end
