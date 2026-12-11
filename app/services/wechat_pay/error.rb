module WechatPay
  # 微信支付侧的错误。code 供前端/日志判断，message 直接展示。
  class Error < StandardError
    attr_reader :code

    def initialize(code, message)
      @code = code
      super(message)
    end
  end
end
