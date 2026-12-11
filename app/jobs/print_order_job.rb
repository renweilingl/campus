# 支付成功后出票。
#
# 原则：打印失败绝不阻断订单。每台打印机一条 print_jobs 记录，
# 失败原因写在 last_error 里，商家端提供「重新打印」——那才是重试入口。
class PrintOrderJob < ApplicationJob
  queue_as :default

  def perform(order_id)
    order = Order.includes(order_items: :order_item_flavors, shop: :user).find_by(id: order_id)
    return if order.nil?

    printers = order.shop.user&.printers&.where(enabled: true)&.to_a || []
    # 没配打印机不是错误：很多档口先只用商家端看单，等设备到了再接
    return if printers.empty?

    content = Printers::Ticket.new(order).render

    printers.each do |printer|
      job = PrintJob.create!(order: order, printer: printer)
      begin
        response = Printers.for(printer).print(content)
        job.update!(status: "printed", printed_at: Time.current, response: response)
      rescue StandardError => e
        job.update!(status: "failed", attempts: job.attempts + 1, last_error: e.message)
        Rails.logger.warn("打印失败 order=#{order.order_no} printer=#{printer.name}: #{e.message}")
      end
    end
  end
end
