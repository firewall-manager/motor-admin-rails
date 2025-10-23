# frozen_string_literal: true

module Motor
  # 查询模块，处理 SQL 查询的渲染、执行和持久化
  module Queries
  end
end

require_relative './queries/render_sql_template'
require_relative './queries/run_query'
require_relative './queries/persistance'
require_relative './queries/postgresql_exec_query'
