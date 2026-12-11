module WechatPay
  # 凭证缺失。生产缺配置要立刻报错，不能静默走本地桩假装下单成功。
  class NotConfigured < Error
    def initialize(message = "微信支付未配置")
      super("WECHAT_PAY_NOT_CONFIGURED", message)
    end
  end
end
