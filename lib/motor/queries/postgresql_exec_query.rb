# frozen_string_literal: true

module Motor
  module Queries
    # PostgreSQL执行查询模块
    # 负责处理PostgreSQL数据库的查询执行
    module PostgresqlExecQuery
      module_function

      # 执行PostgreSQL查询
      # @param conn [ActiveRecord::ConnectionAdapters::PostgreSQLAdapter] 数据库连接
      # @param statement [Array] SQL语句和参数
      # @return [ActiveRecord::Result] 查询结果
      def call(conn, statement)
        if Rails.version.to_f >= 8.0
          result = conn.send(:internal_execute, *statement)
          process_result(conn, result)
        else
          conn.send(:execute_and_clear, *statement) do |result|
            process_result(conn, result)
          end
        end
      end

      # 处理查询结果
      # @param conn [ActiveRecord::ConnectionAdapters::PostgreSQLAdapter] 数据库连接
      # @param result [PG::Result] PostgreSQL查询结果
      # @return [ActiveRecord::Result] 处理后的结果
      def process_result(conn, result)
        types = {}
        fields = result.fields

        fields.each_with_index do |fname, i|
          ftype = result.ftype i
          fmod  = result.fmod i
          types[fname] = conn.send(:get_oid_type, ftype, fmod, fname)
        end

        if conn.respond_to?(:build_result, true)
          conn.send(:build_result, columns: fields, rows: result.values, column_types: types)
        else
          ActiveRecord::Result.new(fields, result.values, types)
        end
      end
    end
  end
end
