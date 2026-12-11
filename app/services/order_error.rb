# 下单链路里可预期的业务错误。
#
# 与 Wechat::Error 分开：那个是"微信侧出了问题"，这个是"这单不该成"。
# code 给小程序判断分支，message 直接 toast，所以文案要能直接给顾客看。
class OrderError < StandardError
  attr_reader :code

  def initialize(message, code: "ORDER_INVALID")
    @code = code
    super(message)
  end
end
