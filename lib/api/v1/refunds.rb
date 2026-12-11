module API
  module V1
    # 微信退款结果回调。与支付回调同一套验签规则，但退款是异步的：
    # 这里确认成功才把订单落到 refunded。
    class Refunds < Base
      format :json

      namespace :refunds do
        namespace :wechat do
          desc "微信退款结果回调"
          post :notify do
            outcome = ::RefundNotifyHandler.call(
              raw_body: env["RAW_POST_DATA"].to_s,
              headers: env
            )

            { code: "SUCCESS", message: "成功", outcome: outcome.to_s }
          rescue ::WechatPay::SignatureError => e
            error!({ code: e.code, message: e.message }, 401)
          rescue ::RefundNotifyHandler::UnknownRefund => e
            Rails.logger.error("退款回调找不到退款单：#{e.message}")
            error!({ code: "REFUND_NOT_FOUND", message: "退款单不存在" }, 404)
          rescue ::WechatPay::Error => e
            error!({ code: e.code, message: e.message }, 400)
          end
        end
      end
    end
  end
end
