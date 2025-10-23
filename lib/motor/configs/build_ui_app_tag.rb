# frozen_string_literal: true

module Motor
  module Configs
    # 构建UI应用标签模块
    # 负责生成前端应用所需的HTML标签和数据
    module BuildUiAppTag
      # 缓存存储配置
      # 开发环境使用空存储，生产环境使用内存存储
      CACHE_STORE =
        if Motor.development?
          ActiveSupport::Cache::NullStore.new
        else
          ActiveSupport::Cache::MemoryStore.new(size: 5.megabytes)
        end

      module_function

      # 构建应用标签
      # @param current_user [User, nil] 当前用户
      # @param current_ability [Ability, nil] 当前权限
      # @param cache_keys [Hash] 缓存键
      # @return [String] HTML标签字符串
      def call(current_user = nil, current_ability = nil, cache_keys: LoadFromCache.load_cache_keys)
        CACHE_STORE.fetch(app_tag_cache_key(cache_keys, current_user, current_ability)) do
          CACHE_STORE.clear

          data = build_data(cache_keys, current_user, current_ability)
          Motor::ApplicationController.helpers.tag.div('', id: 'app', data: data)
        end
      end

      # 生成应用标签缓存键
      # @param cache_keys [Hash] 缓存键
      # @param current_user [User, nil] 当前用户
      # @param current_ability [Ability, nil] 当前权限
      # @return [String] 缓存键字符串
      def app_tag_cache_key(cache_keys, current_user, current_ability)
        key = "#{I18n.locale}#{cache_keys.hash}#{current_user&.id}#{current_ability&.rules_hash}"

        key += Motor::DefineArModels.defined_models_schema_md5.to_s if defined?(Motor::DefineArModels)

        if Rails.env.development?
          key += Digest::MD5.hexdigest(ActiveRecord::Base.descendants.map(&:object_id).sort.join)
        end

        key
      end

      # rubocop:disable Metrics/AbcSize
      # rubocop:disable Metrics/MethodLength
      # 构建应用数据
      # @param cache_keys [Hash] 缓存键
      # @param current_user [User, nil] 当前用户
      # @param current_ability [Ability, nil] 当前权限
      # @return [Hash] 应用数据哈希
      def build_data(cache_keys = {}, current_user = nil, current_ability = nil)
        configs_cache_key = cache_keys[:configs]

        { version: Motor::VERSION,
          current_user: serialize_current_user(current_user),
          current_rules: current_ability.serialized_rules,
          audits_count: Motor::Audit.count,
          i18n: i18n_data,
          base_path: Motor::Admin.routes.url_helpers.motor_path,
          cable_path: Motor::Admin.routes.url_helpers.try(:motor_cable_path),
          admin_settings_path: Rails.application.routes.url_helpers.try(:admin_settings_general_path),
          active_storage_direct_uploads_enabled: ENV['MOTOR_ACTIVE_STORAGE_DIRECT_UPLOADS_ENABLED'].present?,
          schema: Motor::BuildSchema.call(cache_keys, current_ability),
          header_links: header_links_data_hash(current_user, current_ability, configs_cache_key),
          homepage_layout: homepage_layout_data_hash(configs_cache_key),
          databases: database_names,
          queries: queries_data_hash(build_cache_key(cache_keys, :queries, current_user, current_ability),
                                     current_ability),
          dashboards: dashboards_data_hash(build_cache_key(cache_keys, :dashboards, current_user, current_ability),
                                           current_ability),
          alerts: alerts_data_hash(build_cache_key(cache_keys, :alerts, current_user, current_ability),
                                   current_ability),
          forms: forms_data_hash(build_cache_key(cache_keys, :forms, current_user, current_ability), current_ability) }
      end
      # rubocop:enable Metrics/AbcSize
      # rubocop:enable Metrics/MethodLength

      # 获取国际化数据
      # @return [Hash] 国际化数据哈希
      def i18n_data
        I18n.t('motor', default: I18n.t('motor', locale: :en))
      end

      # 序列化当前用户信息
      # @param user [User, nil] 用户对象
      # @return [Hash, nil] 序列化后的用户信息
      def serialize_current_user(user)
        return unless user

        attrs = user.as_json(only: %i[id email first_name last_name])

        attrs['role'] = user.role if user.respond_to?(:role)
        attrs['role_names'] = user.role_names if user.respond_to?(:role_names)

        attrs
      end

      # 构建缓存键
      # @param cache_keys [Hash] 缓存键
      # @param key [Symbol] 键名
      # @param current_user [User, nil] 当前用户
      # @param current_ability [Ability, nil] 当前权限
      # @return [String] 缓存键字符串
      def build_cache_key(cache_keys, key, current_user, current_ability)
        "#{cache_keys[key].hash}#{current_user&.id}#{current_ability&.rules_hash}"
      end

      # 构建头部链接数据哈希
      # @param current_user [User, nil] 当前用户
      # @param current_ability [Ability, nil] 当前权限
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 头部链接数组
      def header_links_data_hash(current_user, current_ability, cache_key = nil)
        configs = Motor::Configs::LoadFromCache.load_configs(cache_key: cache_key)

        links = configs.find { |c| c.key == 'header.links' }&.value || []
        links = add_default_links(links)

        return links unless current_user
        return links if current_ability.can?(:manage, :all)

        filter_links_for_user(current_user, links)
      end

      # 添加默认链接
      # @param links [Array] 现有链接数组
      # @return [Array] 包含默认链接的数组
      def add_default_links(links)
        new_links = links.clone

        unless links.find { |l| l['link_type'] == 'forms' }
          new_links.unshift({ 'name' => I18n.t('motor.forms'), 'link_type' => 'forms' })
        end

        unless links.find { |l| l['link_type'] == 'reports' }
          new_links.unshift({ 'name' => I18n.t('motor.reports'), 'link_type' => 'reports' })
        end

        new_links
      end

      # 根据用户权限过滤链接
      # @param current_user [User] 当前用户
      # @param links [Array] 链接数组
      # @return [Array] 过滤后的链接数组
      def filter_links_for_user(current_user, links)
        links.select do |link|
          conditions = link['conditions']

          next true if conditions.blank?

          conditions.all? do |cond|
            field_name =
              if cond['field'] == 'role' && !current_user.respond_to?(:role)
                :role_names
              else
                cond['field'].to_sym
              end

            next false unless field_name.in?(%i[email role role_names])
            next false unless current_user.respond_to?(field_name)

            Array.wrap(current_user.public_send(field_name)).intersection(Array.wrap(cond['value'])).present?
          end
        end
      end

      # 构建首页布局数据哈希
      # @param cache_key [String, nil] 缓存键
      # @return [Array] 首页布局数据
      def homepage_layout_data_hash(cache_key = nil)
        configs = Motor::Configs::LoadFromCache.load_configs(cache_key: cache_key)

        configs.find { |c| c.key == 'homepage.layout' }&.value || []
      end

      # 获取数据库名称列表
      # @return [Array] 数据库名称数组
      def database_names
        if defined?(Motor::EncryptedConfig)
          Motor::DatabaseClasses.constants.map { |e| e.to_s.titleize }
        elsif ActiveRecord::Base.configurations.try(:configurations)
          ActiveRecord::Base.configurations.configurations
                            .select { |c| c.env_name == Rails.env }
                            .map { |c| c.try(:name) || c.try(:spec_name) }.compact
        else
          ['primary']
        end
      end

      # 构建查询数据哈希
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [Array] 查询数据数组
      def queries_data_hash(cache_key = nil, current_ability = nil)
        Motor::Configs::LoadFromCache.load_queries(cache_key: cache_key, current_ability: current_ability)
                                     .as_json(only: %i[id name updated_at],
                                              include: { tags: { only: %i[id name] } })
      end

      # 构建仪表板数据哈希
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [Array] 仪表板数据数组
      def dashboards_data_hash(cache_key = nil, current_ability = nil)
        Motor::Configs::LoadFromCache.load_dashboards(cache_key: cache_key, current_ability: current_ability)
                                     .as_json(only: %i[id title updated_at],
                                              include: { tags: { only: %i[id name] } })
      end

      # 构建警报数据哈希
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [Array] 警报数据数组
      def alerts_data_hash(cache_key = nil, current_ability = nil)
        Motor::Configs::LoadFromCache.load_alerts(cache_key: cache_key, current_ability: current_ability)
                                     .as_json(only: %i[id name is_enabled updated_at],
                                              include: { tags: { only: %i[id name] } })
      end

      # 构建表单数据哈希
      # @param cache_key [String, nil] 缓存键
      # @param current_ability [Ability, nil] 当前权限
      # @return [Array] 表单数据数组
      def forms_data_hash(cache_key = nil, current_ability = nil)
        Motor::Configs::LoadFromCache.load_forms(cache_key: cache_key, current_ability: current_ability)
                                     .as_json(only: %i[id name updated_at],
                                              include: { tags: { only: %i[id name] } })
      end
    end
  end
end
