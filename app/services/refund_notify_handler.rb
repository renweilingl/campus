# 退款回调。
#
# 与支付回调同一套验签/解密，区别是微信退款是异步的：
# 接口返回 SUCCESS 只代表受理成功，终态必须等这里或主动查单确认。
class RefundNotifyHandler
  class UnknownRefund < StandardError; end

  class << self
    def call(raw_body:, headers:)
      raise WechatPay::SignatureError unless WechatPay::Verifier.valid?(raw_body, headers)

      payload = WechatPay::Cipher.decrypt(parsed_body(raw_body)["resource"])
      refund = Refund.find_by(out_refund_no: payload["out_refund_no"])
      raise UnknownRefund, "回调里的退款单不存在：#{payload['out_refund_no']}" if refund.nil?

      apply!(refund: refund, payload: payload)
    end

    # 退款成功才把订单落到 refunded，顺带回补库存（拒单/取消场景，菜没做出去）
    def apply!(refund:, payload:)
      status = payload["refund_status"]
      return :ignored if status.blank?

      Refund.transaction do
        refund.lock!

        case status
        when "SUCCESS"
          refund.update!(status: "success", refund_id: payload["refund_id"],
                         succeeded_at: Time.current, notify_payload: payload)
          settle_order!(refund)
          :success
        when "ABNORMAL", "CLOSED"
          refund.update!(status: "failed", notify_payload: payload)
          order = refund.order
          order.fail_refund! if order.refunding?
          :failed
        else
          # PROCESSING：受理中，等下一次回调
          refund.update!(notify_payload: payload)
          :pending
        end
      end
    end

    private
      def settle_order!(refund)
        order = refund.order
        order.finish_refund! if order.refunding?
        order.release_stock!
        # 退款成功后打印任务没有意义了，标失败避免店员再补打
        order.print_jobs.pending.update_all(status: "failed", last_error: "订单已退款")
      end

      def parsed_body(raw_body)
        JSON.parse(raw_body)
      rescue JSON::ParserError
        raise WechatPay::Error.new("WECHAT_PAY_BAD_BODY", "退款回调报文无法解析")
      end
  end
end
