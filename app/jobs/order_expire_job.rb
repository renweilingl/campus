# 超时未支付关单。
#
# 必须是「先查单，再关单」：回调可能丢了但用户其实已经付了钱，
# 直接关单会让钱收了、单子却关掉。查单确认 SUCCESS 就先入账。
class OrderExpireJob < ApplicationJob
  queue_as :payments

  def perform(order_id)
    order = Order.find_by(id: order_id)
    return if order.nil? || !order.pending_payment?

    return if paid_by_query?(order)

    WechatPay::Client.close(order.order_no)
    order.close!
    order.release_stock!
  rescue WechatPay::Error => e
    # 关单/查单失败时不落本地的终态：微信那边可能还能付，
    # 本地先关掉就会出现"付款成功但订单已关闭"。留给 OrderSweepJob 下一分钟再试。
    Rails.logger.warn("超时关单失败 order=#{order_id}：#{e.class}: #{e.message}")
  end

  private
    def paid_by_query?(order)
      return false unless WechatPay::Client.configured?

      state = WechatPay::Client.query(order.order_no)
      return false unless state.present? && state[:trade_state] == "SUCCESS"

      PaymentNotifyHandler.mark_paid!(
        order: order,
        transaction_id: state[:transaction_id],
        payload: state.deep_stringify_keys
      )
      true
    end
end
