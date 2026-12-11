# 业务单号，同时作为微信支付的 out_trade_no。
#
# 微信要求 6-32 位 [0-9A-Za-z_-|*]，这里用「秒级时间 + 6 位 36 进制随机」共 18 位：
# 秒级时间让人一眼能看出下单时间，随机后缀把同秒撞号概率压到百万分之一以下。
# 唯一索引是最后一道闸——真撞了由 DB 拒绝，不会出现两单同号。
class OrderNumber
  RANDOM_BASE = 36**6

  class << self
    def generate(now = Time.current)
      "#{now.strftime('%y%m%d%H%M%S')}#{SecureRandom.random_number(RANDOM_BASE).to_s(36).rjust(6, '0')}"
    end
  end
end
