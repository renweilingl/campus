# 退款单。
#
# 微信退款是异步的：接口返回 SUCCESS 只代表受理成功，终态必须等退款回调或主动查单。
# 所以这里从 pending 起，只有确认成功才写 succeeded_at。
class Refund < ApplicationRecord
  belongs_to :order
  belongs_to :payment

  STATUSES = %w[pending success failed].freeze
  STATUS_LABELS = { "pending" => "退款中", "success" => "已退款", "failed" => "退款失败" }.freeze

  validates :out_refund_no, presence: { message: "不能为空" },
                            uniqueness: { message: "已被使用" }
  validates :status, inclusion: { in: STATUSES, message: "不是合法状态" }
  validates :amount, numericality: { only_integer: true, greater_than: 0, message: "必须大于 0" }

  STATUSES.each do |name|
    define_method(:"#{name}?") { status == name }
  end

  def status_label
    STATUS_LABELS.fetch(status, status)
  end
end
