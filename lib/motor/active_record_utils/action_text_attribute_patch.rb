# frozen_string_literal: true

# 如果定义了 ActionText::Attribute，则为其添加补丁
if defined?(ActionText::Attribute)
  ActionText::Attribute::ClassMethods.prepend(Module.new do
    # 为富文本属性添加 body 方法支持
    # rubocop:disable Naming/PredicateName
    def has_rich_text(*args)
      super

      name = args.first

      # 为 body 赋值创建别名
      alias_method :"#{name}_body=", :"#{name}="

      # 定义 body 获取方法
      define_method(:"#{name}_body") do
        send(name).body&.to_trix_html
      end
    end
    # rubocop:enable Naming/PredicateName
  end)
end
