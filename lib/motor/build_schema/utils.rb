# frozen_string_literal: true

module Motor
  module BuildSchema
    # 工具模块，提供架构构建过程中的通用工具方法
    module Utils
      # 缩写映射表，用于正确显示列名中的缩写
      ABBREVIATIONS = {
        'Id' => 'ID',
        'Uuid' => 'UUID',
        'Url' => 'URL',
        'Iso' => 'ISO',
        'vip' => 'VIP',
        'Ip' => 'IP',
        'Zip' => 'ZIP'
      }.freeze

      module_function

      # 将模型类名转换为 URL 友好的 slug 格式
      # @param model [Class] ActiveRecord 模型类
      # @return [String] 转换后的 slug
      def slugify(model)
        model.name.underscore.pluralize.gsub('/', '__')
      end

      # 将 slug 转换回模型类
      # @param slug [String] 模型 slug
      # @return [Class] 对应的模型类
      def classify_slug(slug)
        slug.singularize.gsub('__', '/').classify.constantize
      end

      # 人性化列名，正确处理缩写
      # @param column_name [String] 列名
      # @return [String] 人性化后的列名
      def humanize_column_name(column_name)
        ABBREVIATIONS.fetch(column_name, column_name.humanize)
      end
    end
  end
end
