# 支付回调处理：唯一可信的支付结果来源。
#
# 三步缺一不可：验签 → 解密 → 在事务里做幂等入账 + 金额核对。
# 控制器只负责把 :success / :duplicate / :anomaly 翻译成 HTTP 200，
# 把异常翻译成 4xx/5xx 让微信重试（重试节奏 15s/15s/30s/3m/10m/20m/30m/30m/30m/60m/3h/3h/3h/6h/6h）。
class PaymentNotifyHandler
  class UnknownOrder < StandardError; end

  class << self
    def call(raw_body:, headers:)
      raise WechatPay::SignatureError unless WechatPay::Verifier.valid?(raw_body, headers)

      payload = WechatPay::Cipher.decrypt(parsed_body(raw_body)["resource"])

      # 非成功态（NOTPAY / CLOSED / PAYERROR）不改单，直接认领，避免微信无意义重试
      return :ignored unless payload["trade_state"] == "SUCCESS"

      order = Order.find_by(order_no: payload["out_trade_no"])
      raise UnknownOrder, "回调里的订单不存在：#{payload['out_trade_no']}" if order.nil?

      mark_paid!(order: order, transaction_id: payload["transaction_id"], payload: payload)
    end

    # 回调与主动查单共用这一条入账路径，保证两条路的结果完全一致
    def mark_paid!(order:, transaction_id:, payload:)
      outcome = :duplicate
      anomaly = nil

      Order.transaction do
        order.lock!

        actual = payload.dig("amount", "total").to_i
        if actual != order.total_amount
          # 金额对不上：绝不发货，落库等人工介入。放在事务外写入，见下面的 create!
          anomaly = { order_id: order.id, expected: order.total_amount,
                      actual: actual, payload: payload }
          outcome = :anomaly
          raise ActiveRecord::Rollback
        end

        # 已经是 paid 及之后的状态：重复回调，直接认领
        raise ActiveRecord::Rollback unless order.pending_payment?

        # 下单时已经落了一条 pending 流水（存 prepay_id），这里把它推进为成功，
        # 不能另建一条——out_trade_no 上有唯一索引，重复插入会被数据库拒掉。
        payment = order.payments.find_or_initialize_by(out_trade_no: order.order_no)
        payment.assign_attributes(
          transaction_id: transaction_id,
          amount: actual,
          status: "success",
          paid_at: Time.current,
          notify_payload: payload
        )
        payment.save!
        order.mark_paid!(transaction_id: transaction_id)

        outcome = :success
      end

      if anomaly
        PaymentAnomaly.create!(anomaly)
        Rails.logger.error(
          "支付金额不一致 order=#{order.order_no} expected=#{anomaly[:expected]} actual=#{anomaly[:actual]}"
        )
      end

      # 事务提交后再入队：否则打印任务可能读到还没提交的订单
      PrintOrderJob.perform_later(order.id) if outcome == :success

      outcome
    rescue ActiveRecord::RecordNotUnique
      # transaction_id 唯一索引兜住了并发重复回调，这就是幂等的最后一道闸
      :duplicate
    end

    private
      def parsed_body(raw_body)
        JSON.parse(raw_body)
      rescue JSON::ParserError
        raise WechatPay::Error.new("WECHAT_PAY_BAD_BODY", "回调报文无法解析")
      end
  end
end
