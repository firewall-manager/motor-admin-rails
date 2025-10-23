# frozen_string_literal: true

module Motor
  # 数据控制器，处理动态数据资源的 CRUD 操作
  class DataController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 包含 IO 参数包装模块
    include Motor::WrapIoParams
    # 包含动态资源加载和授权模块
    include Motor::LoadAndAuthorizeDynamicResource

    # 在更新和创建操作前包装 IO 参数
    before_action :wrap_io_params, only: %i[update create]

    # 获取数据资源列表
    def index
      # 调用 API 查询服务获取资源
      @resources = Motor::ApiQuery.call(@resources, params)

      if params[:format] == 'csv'
        # 如果请求 CSV 格式，生成 CSV 数据
        render plain: Motor::ActiveRecordUtils.generate_csv_for_relation(@resources, reset_limit: true)
      else
        # 否则返回 JSON 响应，包含数据和元数据
        render json: {
          data: Motor::ApiQuery::BuildJson.call(@resources, params, current_ability),
          meta: Motor::ApiQuery::BuildMeta.call(@resources, params)
        }
      end
    end

    # 显示单个数据资源
    def show
      # 渲染单个资源的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@resource, params, current_ability) }
    end

    # 创建新数据资源
    def create
      if @associated_resource
        # 如果有关联资源
        if @resource_class.reflections[params[:association]].through_reflection?
          # 如果是通过关联，直接保存关联资源
          @associated_resource.save!
          @resource = @associated_resource
        else
          # 否则通过关联创建资源
          @resource.public_send(params[:association].to_sym).create!(resource_params) do |resource|
            @resource = resource
          end
        end
      else
        # 直接保存资源
        @resource.save!
      end

      # 渲染创建的资源 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@resource, params, current_ability) }
    rescue ActiveRecord::RecordInvalid
      # 处理验证错误
      render json: { errors: @resource.errors }, status: :unprocessable_entity
    end

    # 更新数据资源
    def update
      # 更新资源参数
      @resource.update!(resource_params)

      # 渲染更新后的资源 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@resource, params, current_ability) }
    rescue ActiveRecord::RecordInvalid
      # 处理验证错误
      render json: { errors: @resource.errors }, status: :unprocessable_entity
    end

    # 删除数据资源
    def destroy
      if @resource.respond_to?(:deleted_at)
        # 如果支持软删除，设置删除时间戳
        @resource.update(deleted_at: Time.current)
      elsif @resource.respond_to?(:archived_at)
        # 如果支持归档，设置归档时间戳
        @resource.update(archived_at: Time.current)
      else
        # 否则直接删除
        @resource.destroy!
      end

      # 返回成功状态
      head :ok
    end

    # 执行资源方法
    def execute
      # 获取资源配置
      resource_preferences = Motor::Resource.find_by(name: @resource.class.name.underscore).preferences
      # 查找指定的方法
      resource_action = resource_preferences[:actions].find { |a| a.dig(:preferences, :method_name) == params[:method] }

      # 授权执行方法
      authorize!(resource_action[:name].to_sym, @resource)

      # 执行方法
      @resource.public_send(params[:method].to_sym)

      # 返回成功状态
      head :ok
    end

    private

    # 允许的资源参数
    def resource_params
      if params[:data].present?
        params.require(:data).permit!
      else
        {}
      end
    end
  end
end
