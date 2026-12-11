# 全额退款。
#
# 微信退款是异步的：接口返回 SUCCESS 只代表受理成功，订单先落到 refunding，
# 真正的终态由 RefundNotifyHandler 在退款回调里写。
# 本地没配商户凭证时（开发/测试）走桩，直接把退款标记成功，方便把链路演示完整。
module Orders
  class Refund
    class << self
      def call(order:, reason: nil)
        unless order.refundable?
          raise OrderError.new("当前状态不能退款", code: "REFUND_NOT_ALLOWED")
        end

        payment = order.successful_payment
        refund = nil

        Order.transaction do
          refund = order.refunds.create!(
            payment: payment,
            # 长度与字符集都在微信限制内；同一单只可能退一次全额
            out_refund_no: "R#{order.order_no}",
            amount: order.total_amount,
            reason: reason.presence || "商家退款",
            status: "pending"
          )
          order.start_refund!
        end

        accept_refund!(refund, payment)
        refund
      end

      private
        def accept_refund!(refund, payment)
          response = WechatPay::Client.refund(
            out_trade_no: refund.order.order_no,
            out_refund_no: refund.out_refund_no,
            refund_amount: refund.amount,
            total_amount: payment.amount,
            reason: refund.reason
          )

          refund.update!(refund_id: response[:refund_id], notify_payload: response)

          # 桩模式没有真实回调，直接按成功处理；生产必须等退款回调
          return unless response[:stub]

          RefundNotifyHandler.apply!(
            refund: refund,
            payload: { "refund_status" => "SUCCESS", "refund_id" => "dev_#{refund.out_refund_no}" }
          )
        rescue WechatPay::Error => e
          refund.update!(status: "failed")
          refund.order.fail_refund! if refund.order.refunding?
          raise
        end
    end
  end
end
