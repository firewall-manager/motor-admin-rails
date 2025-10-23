# frozen_string_literal: true

module Motor
  # IO 参数包装模块，处理文件上传等 IO 相关参数
  module WrapIoParams
    private

    # 递归包装 IO 参数，将字符串转换为 StringIO 对象
    def wrap_io_params(hash = params)
      hash.each do |key, value|
        if key == 'io'
          # 将 io 参数的值转换为 StringIO 对象，使用 ISO-8859-1 编码
          hash[key] = StringIO.new(value.encode('ISO-8859-1'))
        elsif value.is_a?(ActionController::Parameters)
          # 递归处理嵌套的参数对象
          wrap_io_params(value)
        end
      end

      hash
    end
  end
end
