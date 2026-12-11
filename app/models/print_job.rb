# 打印任务。
#
# 打印失败绝不阻断订单：本表就是重试队列，商家端「重新打印」再建一条新记录。
# response 存厂商原始返回，出问题时要能回溯是打印机离线还是参数错。
class PrintJob < ApplicationRecord
  belongs_to :order
  belongs_to :printer

  STATUSES = %w[pending printed failed].freeze
  STATUS_LABELS = { "pending" => "待打印", "printed" => "已打印", "failed" => "打印失败" }.freeze

  validates :status, inclusion: { in: STATUSES, message: "不是合法状态" }

  scope :pending, -> { where(status: "pending") }
  scope :failed, -> { where(status: "failed") }

  STATUSES.each do |name|
    define_method(:"#{name}?") { status == name }
  end

  def status_label
    STATUS_LABELS.fetch(status, status)
  end
end
