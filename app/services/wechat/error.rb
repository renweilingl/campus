module Wechat
  # 微信侧返回的业务错误。code 供前端判断，message 直接给用户看。
  class Error < StandardError
    attr_reader :code

    def initialize(code, message)
      @code = code
      super(message)
    end
  end
end
