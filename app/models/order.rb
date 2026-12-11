# 订单。
#
# 状态迁移只允许走下面几个显式方法（mark_paid! / accept! / ready! / complete! /
# cancel! / close! / start_refund!），每个方法内部用 with_lock 校验 from 状态。
# 控制器里直接 update(status: ...) 是这类系统最常见的数据腐烂源头，所以这里
# 刻意不定义 ActiveRecord enum——enum 会顺手生成 paid! 这类绕过校验的方法。
class Order < ApplicationRecord
  class InvalidTransition < StandardError; end

  belongs_to :shop
  belongs_to :customer

  has_many :order_items, dependent: :destroy
  has_many :order_item_flavors, through: :order_items
  has_many :print_jobs, dependent: :destroy
  # 顺序要紧：refunds 同时指向 orders 和 payments，必须先于 payments 删，
  # 否则 refunds.payment_id 的外键会挡住 payments 的删除（真实踩到过）。
  has_many :refunds, dependent: :destroy
  has_many :payments, dependent: :destroy
  has_many :payment_anomalies, dependent: :destroy

  # 成功的那笔支付：详情页要展示微信支付单号，退款也要基于它发起
  has_one :successful_payment, -> { where(status: "success") }, class_name: "Payment"

  STATUSES = %w[
    pending_payment paid accepted ready completed cancelled closed refunding refunded refund_failed
  ].freeze

  STATUS_LABELS = {
    "pending_payment" => "待支付",
    "paid" => "待接单",
    "accepted" => "制作中",
    "ready" => "待取餐",
    "completed" => "已完成",
    "cancelled" => "已取消",
    "closed" => "已关闭",
    "refunding" => "退款中",
    "refunded" => "已退款",
    "refund_failed" => "退款失败"
  }.freeze

  # 商家端「超时未接单」的红线：校园午高峰 3 分钟就该有人接
  ACCEPT_TIMEOUT = 5.minutes
  # 未支付订单的有效期，同时下发给微信 time_expire
  PAYMENT_TTL = 15.minutes

  TRANSITIONS = {
    "pending_payment" => %w[paid cancelled closed],
    "paid" => %w[accepted refunding],
    "accepted" => %w[ready refunding],
    "ready" => %w[completed refunding],
    "refunding" => %w[refunded refund_failed]
  }.freeze

  PICKUP_TYPE_LABELS = { "pickup" => "自提", "delivery" => "配送" }.freeze

  scope :recent, -> { order(created_at: :desc) }
  scope :today, -> { where(created_at: Time.current.beginning_of_day..) }
  # 待支付：超时关单任务和兜底扫描都按这个集合找漏网的单
  scope :pending_payment, -> { where(status: "pending_payment") }
  # 商家端工作台的三段：要处理的、在做着的、已结束的
  scope :pending_accept, -> { where(status: "paid") }
  scope :in_progress, -> { where(status: %w[accepted ready]) }
  scope :finished, -> { where(status: %w[completed cancelled closed refunded refund_failed]) }
  scope :unsettled, -> { where(status: %w[pending_payment paid accepted ready refunding]) }

  validates :order_no, presence: { message: "不能为空" },
                       uniqueness: { message: "已被使用" },
                       length: { maximum: 32, message: "不能超过 32 个字符" }
  validates :status, inclusion: { in: STATUSES, message: "不是合法状态" }
  validates :pickup_type, inclusion: { in: PICKUP_TYPE_LABELS.keys, message: "不是合法取餐方式" }
  validates :goods_amount, :packaging_fee, :delivery_fee, :discount_amount, :total_amount,
            numericality: { only_integer: true, greater_than_or_equal_to: 0,
                            message: "必须是不小于 0 的整数" }
  validates :remark, length: { maximum: 200, message: "不能超过 200 个字符" }, allow_blank: true

  STATUSES.each do |name|
    define_method(:"#{name}?") { status == name }
  end

  # ---- 状态迁移：唯一入口 ----

  def transition_to!(to, **attrs)
    with_lock do
      unless TRANSITIONS.fetch(status, []).include?(to)
        raise InvalidTransition,
              "#{STATUS_LABELS.fetch(status, status)}不能变成#{STATUS_LABELS.fetch(to, to)}"
      end

      update!(attrs.merge(status: to))
    end
  end

  # 支付成功只由回调/主动查单触发；transaction_id 同时写进 payments
  def mark_paid!(transaction_id:, paid_at: Time.current)
    transition_to!("paid", paid_at: paid_at, transaction_id: transaction_id)
  end

  def accept!
    transition_to!("accepted", accepted_at: Time.current)
  end

  def ready!
    transition_to!("ready", ready_at: Time.current)
  end

  def complete!
    transition_to!("completed", completed_at: Time.current)
  end

  def cancel!(by:, reason: nil)
    transition_to!("cancelled", cancelled_at: Time.current, cancel_by: by,
                                 cancel_reason: reason.presence || "顾客取消")
  end

  def close!(reason: "超时未支付", by: "system")
    transition_to!("closed", closed_at: Time.current, cancel_by: by, cancel_reason: reason)
  end

  def start_refund!
    transition_to!("refunding")
  end

  def finish_refund!
    transition_to!("refunded")
  end

  def fail_refund!
    transition_to!("refund_failed")
  end

  # ---- 展示与判断 ----

  def status_label
    STATUS_LABELS.fetch(status, status)
  end

  def pickup_type_label
    PICKUP_TYPE_LABELS.fetch(pickup_type, pickup_type)
  end

  def item_count
    order_items.sum(:quantity)
  end

  # 待接单且已等过红线的单：列表标红、概览告警都用这一个口径
  def accept_overdue?
    paid? && paid_at.present? && paid_at <= ACCEPT_TIMEOUT.ago
  end

  # 已支付到现在的等待分钟数；未支付返回 nil，免得前端把"等待 0 分钟"当新单
  def waiting_minutes
    return unless paid_at.present?

    [ (Time.current - paid_at) / 60, 0 ].max.floor
  end

  def expire_soon?
    pending_payment? && expire_at.present? && expire_at <= 2.minutes.from_now
  end

  def refundable?
    %w[paid accepted ready].include?(status) && successful_payment.present?
  end

  # 库存回补：幂等，靠 stock_released_at 兜住重复调用
  def release_stock!
    with_lock do
      next if stock_released_at.present?

      order_items.each do |item|
        # 菜品可能已被物理删除（历史脏数据），补不到就跳过，不让整单回补失败
        Good.where(id: item.good_id).update_all([ "stock = stock + ?", item.quantity ])
      end
      update!(stock_released_at: Time.current)
    end
  end

  # 小票和详情页共用的取餐号展示：三位定宽，店员喊号不会念错位
  def pickup_label
    pickup_no.present? ? format("%03d", pickup_no) : order_no.last(4)
  end
end
