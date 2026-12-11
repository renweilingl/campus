# 每分钟兜底扫一遍超时未支付的单。
#
# OrderExpireJob 靠 set(wait_until:) 挂的延迟任务，进程重启/Solid Queue 清洗任务时可能丢，
# 丢了订单就永久卡在待支付。这个 Job 不依赖任何延迟任务，只按 expire_at 找漏网的。
class OrderSweepJob < ApplicationJob
  queue_as :payments

  def perform
    Order.pending_payment.where(expire_at: ..Time.current).find_each do |order|
      OrderExpireJob.perform_later(order.id)
    end
  end
end
