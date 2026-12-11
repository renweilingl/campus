# 支付异常留痕。
#
# 回调金额与订单金额对不上时绝不发货：落一条记录 + 告警，人工介入。
# 这类记录要能长期保留，所以独立成表，而不用 payments 上的日志字段凑合。
class PaymentAnomaly < ApplicationRecord
  belongs_to :order

  validates :expected, :actual, numericality: { only_integer: true,
                                                greater_than_or_equal_to: 0,
                                                message: "必须是不小于 0 的整数" }

  scope :unresolved, -> { where(resolved: false) }
end
