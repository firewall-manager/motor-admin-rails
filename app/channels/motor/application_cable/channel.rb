# frozen_string_literal: true

module Motor
  # 虚拟通道类，当 ActionCable 不可用时提供空实现
  class DummyChannel
    # 空广播方法，不执行任何操作
    def self.broadcast_to(*_args)
      nil
    end
  end

  module ApplicationCable
    # 应用通道基类，根据 ActionCable 是否可用选择不同的基类
    class Channel < defined?(ActionCable) ? ActionCable::Channel::Base : Motor::DummyChannel
    end
  end
end
