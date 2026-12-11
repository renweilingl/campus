module API
  module V1
    # 微信支付回调。
    #
    # 这个接口不吃 token（微信不带 Authorization），鉴权完全靠验签。
    # 返回体必须是 {"code":"SUCCESS","message":"成功"}；返回 4xx/5xx 微信会按
    # 15s/15s/30s/3m/10m/... 一路重试到 24 小时。
    class Payments < Base
      format :json

      # 必须用 namespace 层层声明：`post "wechat/notify"` 会被 Grape 当成单个路径段，
      # 最终拍成 /v1/wechat/notify，和退款回调撞车。
      namespace :payments do
        namespace :wechat do
          desc "微信支付结果回调"
          post :notify do
            outcome = ::PaymentNotifyHandler.call(
              raw_body: env["RAW_POST_DATA"].to_s,
              headers: env
            )

            { code: "SUCCESS", message: "成功", outcome: outcome.to_s }
          rescue ::WechatPay::SignatureError => e
            # 必须 401：回 200 微信会认为已处理，不再重试，钱就悬在半空
            error!({ code: e.code, message: e.message }, 401)
          rescue ::PaymentNotifyHandler::UnknownOrder => e
            Rails.logger.error("支付回调找不到订单：#{e.message}")
            error!({ code: "ORDER_NOT_FOUND", message: "订单不存在" }, 404)
          rescue ::WechatPay::Error => e
            error!({ code: e.code, message: e.message }, 400)
          end
        end
      end
    end
  end
end
