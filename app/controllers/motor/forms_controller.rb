# frozen_string_literal: true

module Motor
  # 表单控制器，处理动态表单的配置和管理
  class FormsController < ApiBaseController
    # 包装参数，将参数包装在 :data 键下，排除 include 和 fields 参数
    wrap_parameters :data, except: %i[include fields]

    # 加载和授权表单资源，只对指定操作生效
    load_and_authorize_resource :form, only: %i[index show update destroy]

    # 创建前构建表单对象
    before_action :build_form, only: :create
    # 对创建操作进行授权
    authorize_resource :form, only: :create

    # 获取表单列表
    def index
      # 渲染活跃表单的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@forms.active, params, current_ability) }
    end

    # 显示单个表单
    def show
      # 渲染单个表单的 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@form, params, current_ability) }
    end

    # 创建新表单
    def create
      if Motor::Forms::Persistance.name_already_exists?(@form)
        # 如果名称已存在，返回错误响应
        render json: { errors: [{ source: 'name', detail: 'Name already exists' }] }, status: :unprocessable_entity
      else
        # 在事务中保存表单
        ApplicationRecord.transaction { @form.save! }
        # 写入配置文件
        Motor::Configs::WriteToFile.call

        # 渲染创建的表单 JSON 响应
        render json: { data: Motor::ApiQuery::BuildJson.call(@form, params, current_ability) }
      end
    rescue ActiveRecord::RecordNotUnique
      # 如果记录不唯一，重试
      retry
    end

    # 更新表单
    def update
      # 从参数更新表单
      Motor::Forms::Persistance.update_from_params!(@form, form_params)
      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 渲染更新后的表单 JSON 响应
      render json: { data: Motor::ApiQuery::BuildJson.call(@form, params, current_ability) }
    rescue Motor::Forms::Persistance::NameAlreadyExists
      # 处理名称已存在错误
      render json: { errors: [{ source: 'name', detail: 'Name already exists' }] }, status: :unprocessable_entity
    end

    # 删除表单（软删除）
    def destroy
      # 设置删除时间戳
      @form.update!(deleted_at: Time.current)

      # 写入配置文件
      Motor::Configs::WriteToFile.call

      # 返回成功状态
      head :ok
    end

    private

    # 构建表单对象
    def build_form
      @form = Motor::Forms::Persistance.build_from_params(form_params)
    end

    # 允许的表单参数
    def form_params
      params.require(:data).permit(:name, :description, :api_path, :http_method,
                                   :api_config_name, preferences: {}, tags: [])
    end
  end
end
