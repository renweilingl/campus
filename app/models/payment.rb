# 支付流水。
#
# 真实结果只认微信回调或主动查单——小程序 wx.requestPayment 的 success 仅代表
# 用户侧完成，不能据此发货。transaction_id 的唯一索引是重复回调的最后一道闸。
class Payment < ApplicationRecord
  belongs_to :order

  # 退款单挂在支付流水上（refunds.payment_id 外键）；删流水前必须先删它
  has_many :refunds, dependent: :destroy

  STATUSES = %w[pending success closed failed].freeze
  STATUS_LABELS = {
    "pending" => "待支付",
    "success" => "已支付",
    "closed" => "已关闭",
    "failed" => "支付失败"
  }.freeze

  validates :out_trade_no, presence: { message: "不能为空" },
                           uniqueness: { message: "已被使用" }
  validates :status, inclusion: { in: STATUSES, message: "不是合法状态" }
  validates :amount, numericality: { only_integer: true, greater_than_or_equal_to: 0,
                                     message: "必须是不小于 0 的整数" }

  STATUSES.each do |name|
    define_method(:"#{name}?") { status == name }
  end

  def status_label
    STATUS_LABELS.fetch(status, status)
  end
end
