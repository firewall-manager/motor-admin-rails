# frozen_string_literal: true

module Motor
  module Alerts
    # Slack 发送器模块，处理向 Slack 发送警报消息
    module SlackSender
      # Markdown 链接转换正则表达式
      MARKDOWN_LINK_TRANSFORM_REGEXP = /\[(.+?)\]\((.+?)\)/.freeze
      # Markdown 路径转换正则表达式
      MARKDOWN_PATHS_TRANSFORM_REGEXP = /\n\s*\#{1,5}\s*(.*)\n?/.freeze
      # Markdown 标题转换正则表达式
      MARKDOWN_HEADING_TRANSFORM_REGEXP = /\n\s*\#{1,5}\s*(.*)\n?/.freeze
      # Markdown 粗体转换正则表达式
      MARKDOWN_BOLD_TRANSFORM_REGEXP = /[*_]{2}/.freeze

      # 默认文件名
      DEFAULT_FILENAME = 'data.csv'

      module_function

      # 发送 Slack 警报
      def call(alert, conversation_id, slack_user: nil)
        # 加载查询数据
        query_result = load_data(alert, slack_user)

        if alert.query.preferences[:visualization] == 'markdown'
          # 渲染 Markdown 格式的消息
          text = [build_query_link(alert), render_markdown(alert, query_result)].join

          # 发送 Markdown 消息
          Slack::Client.send_message(channel: conversation_id,
                                     as_user: slack_user.present?,
                                     text: text)
        else
          # 发送普通消息和 CSV 文件
          Slack::Client.send_message(channel: conversation_id,
                                     as_user: slack_user.present?,
                                     text: build_alert_message(alert))
          Slack::Client.send_file(channels: conversation_id,
                                  content: generate_csv(query_result),
                                  filename: DEFAULT_FILENAME)
        end
      end

      # 构建警报消息
      def build_alert_message(alert)
        <<~MARKDOWN
          #{build_query_link(alert)}
          #{alert.description}
        MARKDOWN
      end

      # 构建查询链接
      def build_query_link(alert)
        link = Motor::Admin.routes.url_helpers.motor_ui_query_url(alert.query_id, host: Motor.app_host)

        "*<#{link}|#{alert.name}>*"
      end

      # 渲染 Markdown 内容
      def render_markdown(alert, query_result)
        # 将查询结果转换为参数哈希
        params = query_result.columns.pluck(:name).zip(query_result.data[0]).to_h.symbolize_keys

        # 使用 Mustache 模板渲染 Markdown
        markdown =
          ["\n", Mustache.render(alert.query.preferences[:visualization_options][:markdown], **params)].join

        # 转换 Markdown 格式为 Slack 格式
        markdown.gsub(/\((.*)\)/, "(http://#{Motor.app_host}\\1)")
                .gsub(MARKDOWN_LINK_TRANSFORM_REGEXP, '<\2|\1>')
                .gsub(MARKDOWN_HEADING_TRANSFORM_REGEXP, "\n\n*\\1*")
                .gsub(MARKDOWN_BOLD_TRANSFORM_REGEXP, '*')
      end

      # 生成 CSV 数据
      def generate_csv(query_result)
        # 构建 CSV 行：列名 + 数据行
        rows = [query_result.columns.pluck(:name)] + query_result.data

        # 转换为 CSV 格式
        rows.map(&:to_csv).join
      end

      # 加载查询数据
      def load_data(alert, slack_user = nil)
        if slack_user
          # 如果有 Slack 用户，传递用户邮箱作为变量
          Queries::RunQuery.call(alert.query, variables_hash: { current_user_email: slack_user['email'] })
        else
          # 否则执行普通查询
          Queries::RunQuery.call(alert.query)
        end
      end
    end
  end
end
