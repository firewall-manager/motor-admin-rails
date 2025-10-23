# frozen_string_literal: true

module Motor
  module Queries
    # 运行查询模块
    # 负责执行SQL查询并处理结果
    module RunQuery
      # 默认查询限制
      DEFAULT_LIMIT = 100_000

      # 查询结果结构体
      QueryResult = Struct.new(:data, :columns, :error, keyword_init: true)

      # 子查询名称
      SUBQUERY_NAME = '__query__'

      # 语句变量正则表达式
      STATEMENT_VARIABLE_REGEXP = /\$\d+/.freeze
      # PostgreSQL错误正则表达式
      PG_ERROR_REGEXP = /\APG.+ERROR:/.freeze

      # 保留变量
      RESERVED_VARIABLES = %w[current_user_id current_user_email].freeze

      # 数据库URL变量后缀
      DATABASE_URL_VARIABLE_SUFFIX = '_database_url'
      # 查询变量前缀
      QUERY_VARIABLE_PREFIX = 'query_'

      # 数据库链接验证正则表达式
      DB_LINK_VALIDATE_REGEXP = /(.*?)\s*\{\{\s*\w+_database_url\s*\}\}/i.freeze

      # 未知数据库异常
      UnknownDatabase = Class.new(StandardError)
      # 不安全的数据库URL使用异常
      UnsafeDatabaseUrlUsage = Class.new(StandardError)

      module_function

      # 执行查询（可能抛出异常）
      # @param query [Motor::Query] 查询对象
      # @param variables_hash [Hash] 变量哈希
      # @param limit [Integer] 查询限制
      # @param filters [Hash] 过滤器
      # @return [Motor::Queries::RunQuery::QueryResult] 查询结果
      def call!(query, variables_hash: nil, limit: nil, filters: nil)
        # 初始化变量哈希，如果为空则使用空哈希
        variables_hash ||= {}
        # 将变量哈希转换为支持字符串和符号键的哈希
        variables_hash = variables_hash.with_indifferent_access
        # 设置查询限制，如果未指定则使用默认限制
        limit ||= DEFAULT_LIMIT
        # 初始化过滤器，如果为空则使用空哈希
        filters ||= {}

        # 执行查询并获取结果
        result = execute_query(query, limit, variables_hash, filters)

        # 构建查询结果对象，包含数据行和列信息
        QueryResult.new(data: result.rows, columns: build_columns_hash(result))
      end

      # 执行查询（捕获异常）
      # @param query [Motor::Query] 查询对象
      # @param variables_hash [Hash] 变量哈希
      # @param limit [Integer] 查询限制
      # @param filters [Hash] 过滤器
      # @return [Motor::Queries::RunQuery::QueryResult] 查询结果
      def call(query, variables_hash: nil, limit: nil, filters: nil)
        # 调用可能抛出异常的执行方法
        call!(query, variables_hash: variables_hash, limit: limit, filters: filters)
      rescue ActiveRecord::StatementInvalid => e
        # 捕获SQL语句异常，构建错误消息并返回错误结果
        QueryResult.new(error: build_error_message(e))
      end

      # 构建错误消息
      # @param exception [ActiveRecord::StatementInvalid] SQL语句异常
      # @return [String] 处理后的错误消息
      def build_error_message(exception)
        # 移除PostgreSQL错误前缀，去除首尾空格，并将首字母大写
        exception.message.sub(PG_ERROR_REGEXP, '').strip.upcase_first
      end

      # 执行查询
      # @param query [Motor::Query] 查询对象
      # @param limit [Integer] 查询限制
      # @param variables_hash [Hash] 变量哈希
      # @param filters [Hash] 过滤器
      # @return [ActiveRecord::Result] 查询结果
      def execute_query(query, limit, variables_hash, filters)
        # 获取数据库连接类
        connection_class = fetch_connection_class(query)

        # 准备SQL语句和参数
        statement = prepare_sql_statement(connection_class, query, limit, variables_hash, filters)

        # 根据数据库类型选择不同的执行方式
        case connection_class.connection.class.name
        when 'ActiveRecord::ConnectionAdapters::PostgreSQLAdapter'
          # PostgreSQL数据库使用专门的执行方法
          PostgresqlExecQuery.call(connection_class.connection, statement)
        else
          # 其他数据库类型，标准化语句后执行
          statement = normalize_statement_for_sql(connection_class.connection, statement)

          # 执行查询并返回结果
          connection_class.connection.exec_query(*statement)
        end
      end

      # 验证查询安全性
      # @param sql [String] SQL查询语句
      # @raise [UnsafeDatabaseUrlUsage] 当数据库URL变量使用不安全时
      # @return [void]
      def validate_query!(sql)
        # 检查所有数据库URL变量是否都用于dblink函数
        return if sql.scan(DB_LINK_VALIDATE_REGEXP).flatten.all? { |line| line.ends_with?('dblink(') }

        # 如果发现不安全的数据库URL使用，抛出异常
        raise UnsafeDatabaseUrlUsage, 'Database URL variable is allowed only with dblink'
      end

      # 构建列信息哈希
      # @param result [ActiveRecord::Result] 查询结果
      # @return [Array] 列信息数组
      def build_columns_hash(result)
        # 遍历所有列，为每列构建详细信息
        result.columns.map.with_index do |column_name, index|
          # 获取列的ActiveRecord类型类
          column_type_class = result.column_types[column_name]

          # 如果存在类型类，尝试获取类型名称
          column_type = ActiveRecordUtils::Types.find_name_for_type(column_type_class) if column_type_class

          # 如果没有类型信息，从数据值推断类型
          column_type ||=
            begin
              # 查找第一个非空值来推断列类型
              not_nil_value = result.rows.reduce(nil) do |acc, row|
                column = row[index]

                # 找到非空值就停止查找
                break column unless column.nil?

                acc
              end

              # 根据值推断列类型
              fetch_column_type_from_value(not_nil_value)
            end

          # 构建列信息哈希
          {
            name: column_name,
            display_name: column_name.humanize,
            column_type: column_type,
            is_array: column_type.class.to_s == 'ActiveRecord::ConnectionAdapters::PostgreSQL::OID::Array'
          }
        end
      end

      # 从值推断列类型
      # @param value [Object] 列值
      # @return [String] 列类型名称
      def fetch_column_type_from_value(value)
        # 根据值的类型推断列类型
        case value
        when Integer
          'integer'
        when Float
          'float'
        when Time
          'datetime'
        when Date
          'date'
        when TrueClass, FalseClass
          'boolean'
        else
          'string'
        end
      end

      # 准备SQL语句
      # @param connection_class [Class] 数据库连接类
      # @param query [Motor::Query] 查询对象
      # @param limit [Integer] 查询限制
      # @param variables_hash [Hash] 变量哈希
      # @param filters [Hash] 过滤器
      # @return [Array] SQL语句数组
      def prepare_sql_statement(connection_class, query, limit, variables_hash, filters)
        # 合并变量默认值，确保所有变量都有值
        variables = merge_variable_default_values(query.preferences.fetch(:variables, []), variables_hash)

        # 验证查询安全性
        validate_query!(query.sql_body)

        # 渲染SQL模板，替换变量占位符
        sql, query_variables = RenderSqlTemplate.call(query.sql_body, variables)
        # 构建最终的SELECT SQL语句
        select_sql = build_select_sql(connection_class, sql, limit, filters)

        # 构建查询属性数组
        attributes = build_statement_attributes(query_variables)

        # 返回SQL语句数组：[SQL, 类型, 属性]
        [select_sql, 'SQL', attributes]
      end

      # 构建SELECT SQL语句
      # @param connection_class [Class] 数据库连接类
      # @param sql [String] SQL查询语句
      # @param limit [Number] 查询限制
      # @param filters [Hash] 过滤器
      # @return [String] 构建后的SQL语句
      def build_select_sql(connection_class, sql, limit, filters)
        # 标准化SQL语句，去除多余的分号和括号
        sql = normalize_sql(sql)

        # 将原始SQL包装为子查询，并设置别名
        subquery_sql = Arel.sql("(#{sql})").as(connection_class.connection.quote_column_name(SUBQUERY_NAME))

        # 构建过滤器Arel节点
        arel_filters = build_filters_arel(filters)

        # 构建ActiveRecord关系对象
        rel = connection_class.from(subquery_sql)
                              .select(Arel::Table.new(SUBQUERY_NAME)[Arel.star])
                              .where(arel_filters)

        # 为SQL Server以外的数据库添加LIMIT限制
        rel = rel.limit(limit.to_i) unless connection_class.connection.class.name.include?('SQLServerAdapter')

        # 转换为SQL字符串
        rel.to_sql
      end

      # 构建过滤器Arel节点
      # @param filters [Hash] 过滤器哈希
      # @return [Arel::Nodes, nil] Arel过滤器节点
      def build_filters_arel(filters)
        # 如果过滤器为空，返回nil
        return nil if filters.blank?

        # 创建子查询表的Arel表对象
        table = Arel::Table.new(SUBQUERY_NAME)

        # 为每个过滤器创建IN条件
        arel_filters = filters.map { |key, value| table[key].in(value) }

        # 将所有过滤器用AND连接
        arel_filters[1..].reduce(arel_filters.first) { |acc, arel| acc.and(arel) }
      end

      # 构建语句属性
      # @param variables [Array<(String, Object)>] 变量数组
      # @return [Array<ActiveRecord::Relation::QueryAttribute>] 查询属性数组
      def build_statement_attributes(variables)
        # 遍历所有变量，为每个变量创建查询属性
        variables.map do |variable_name, value|
          # 将值转换为数组并遍历每个值
          [value].flatten.map do |val|
            # 如果是数据库URL变量，获取实际的数据库URL
            val = fetch_variable_database_url(variable_name) if variable_name.ends_with?(DATABASE_URL_VARIABLE_SUFFIX)
            # 如果是查询变量，获取查询数据
            val = fetch_query_data(variable_name) if variable_name.starts_with?(QUERY_VARIABLE_PREFIX)

            # 创建查询属性对象
            ActiveRecord::Relation::QueryAttribute.new(
              variable_name,
              val,
              ActiveRecord::Type::Value.new
            )
          end
        end.flatten
      end

      # 获取变量数据库URL
      # @param variable_name [String] 变量名
      # @return [String] 数据库URL
      # @raise [UnknownDatabase] 当数据库未定义时
      def fetch_variable_database_url(variable_name)
        # 从变量名中提取类名（移除_database_url后缀并转换为类名格式）
        class_name = variable_name.delete_suffix(DATABASE_URL_VARIABLE_SUFFIX).classify

        # 获取数据库类的连接配置URL
        Motor::DatabaseClasses.const_get(class_name).connection_db_config.url
      rescue NameError
        # 如果数据库类不存在，抛出未知数据库异常
        raise UnknownDatabase, "#{class_name} database is not defined"
      end

      # 获取查询数据
      # @param variable_name [String] 变量名
      # @return [String] JSON格式的查询数据
      def fetch_query_data(variable_name)
        # 从变量名中提取查询ID并查找查询对象
        query = Motor::Query.find(variable_name.split('_').last)

        # 执行查询获取结果
        result = Motor::Queries::RunQuery.call(query)
        # 获取列名数组
        columns = result.columns.pluck(:name)

        # 将数据行转换为哈希数组，然后转换为JSON
        result.data.map { |row| columns.zip(row).to_h }.to_json
      end

      # 标准化SQL语句
      # @param conn [ActiveRecord::ConnectionAdapters::AbstractAdapter] 数据库连接
      # @param statement [Array] SQL语句数组
      # @return [Array] 标准化后的SQL语句数组
      def normalize_statement_for_sql(conn, statement)
        # 解构SQL语句数组
        sql, _, attributes = statement

        # 替换变量占位符为问号，并提取属性值
        params = [sql.gsub(STATEMENT_VARIABLE_REGEXP, '?'), attributes.map(&:value)]
        # Rails 7.2+需要连接对象作为第一个参数
        params.unshift(conn) if Rails.version.to_f >= 7.2
        # 替换绑定变量
        sql = ActiveRecord::Base.send(:replace_bind_variables, *params)

        # 返回标准化后的SQL语句数组
        [sql, 'SQL', []]
      end

      # 标准化SQL字符串
      # @param sql [String] SQL查询语句
      # @return [String] 标准化后的SQL语句
      def normalize_sql(sql)
        # 去除首尾空格，移除末尾分号，去除开头和结尾的多余括号
        sql.strip.delete_suffix(';').gsub(/\A\)+/, '').gsub(/\z\(+/, '')
      end

      # 合并变量默认值
      # @param variable_configs [Array<Hash>] 变量配置数组
      # @param variables_hash [Hash] 变量哈希
      # @return [Hash] 合并后的变量哈希
      def merge_variable_default_values(variable_configs, variables_hash)
        # 从保留变量开始构建结果哈希
        variable_configs.each_with_object(variables_hash.slice(*RESERVED_VARIABLES)) do |variable, acc|
          # 跳过保留变量
          next if RESERVED_VARIABLES.include?(variable[:name])

          # 优先使用传入的值，其次使用默认值
          acc[variable[:name]] ||= variables_hash[variable[:name]] || variable[:default_value]
        end
      end

      # 获取数据库连接类
      # @param query [Motor::Query] 查询对象
      # @return [Class] 数据库连接类
      def fetch_connection_class(query)
        # 获取查询指定的数据库名称
        database_name = query.preferences[:database]

        # 如果数据库名称为空或为'default'，使用默认连接类
        return default_connection_class if database_name.blank? || database_name == 'default'

        # 如果数据库名称为'primary'，使用默认连接类
        return default_connection_class if database_name == 'primary'

        # 查找ActiveRecord配置中的数据库配置
        ar_configurations = ActiveRecord::Base.configurations.configurations
                                              .find { |c| c.name == database_name && c.env_name == Rails.env }

        if ar_configurations
          # 如果找到AR配置，使用AR配置连接
          fetch_ar_configurations_connection(database_name, ar_configurations)
        else
          # 否则从Motor::DatabaseClasses中获取数据库类
          Motor::DatabaseClasses.const_get(database_name.sub(/\A\d+/, '').parameterize.underscore.classify)
        end
      end

      # 获取AR配置连接
      # @param database_name [String] 数据库名称
      # @param ar_configurations [ActiveRecord::DatabaseConfigurations::Configuration] AR配置
      # @return [Class] 数据库连接类
      def fetch_ar_configurations_connection(database_name, ar_configurations)
        # 尝试从Motor::DatabaseClasses中获取已存在的数据库类
        Motor::DatabaseClasses.const_get(database_name.classify)
      rescue NameError
        # 如果类不存在，创建新的ActiveRecord基类
        klass = Class.new(ActiveRecord::Base)

        # 将新类设置到Motor::DatabaseClasses常量中
        Motor::DatabaseClasses.const_set(database_name.classify, klass)

        # 建立数据库连接
        klass.establish_connection(ar_configurations.name.to_sym)

        # 返回新创建的类
        klass
      end

      # 在连接池中查找连接
      # @param database_name [String] 数据库名称
      # @return [ActiveRecord::ConnectionAdapters::AbstractAdapter, nil] 数据库连接
      def find_connection_in_pool(database_name)
        # 在ActiveRecord连接池中查找指定名称的数据库连接
        ActiveRecord::Base.connection_pool.connections.find do |conn|
          conn.pool.db_config.name == database_name
        end
      end

      # 获取默认连接类
      # @return [Class] 默认数据库连接类
      def default_connection_class
        # 按优先级尝试获取默认连接类：ResourceRecord -> ApplicationRecord -> 创建抽象基类
        'ResourceRecord'.safe_constantize ||
          'ApplicationRecord'.safe_constantize ||
          Class.new(ActiveRecord::Base).tap { |e| e.abstract_class = true }
      end
    end
  end
end
