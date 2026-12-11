module WechatPay
  # 验签失败必须回 401：回 200 微信会认为已处理，不再重试，钱就悬在半空
  class SignatureError < Error
    def initialize(message = "回调签名校验失败")
      super("WECHAT_PAY_SIGNATURE_INVALID", message)
    end
  end
end
