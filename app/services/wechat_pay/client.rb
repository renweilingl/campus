# 微信支付 APIv3 客户端。
#
# 手写 OpenSSL 而不是引第三方 gem：签名逻辑只有几十行（见 Signer），
# 自己写反而清楚哪一步错了；项目里 OSS 签名也是同样的路子。
module WechatPay
  class Client
    API_BASE = "https://api.mch.weixin.qq.com"
    # 微信侧接口超时。下单是在事务里调的，这个值直接等于最坏情况下的行锁时间
    TIMEOUT = 10
    # 商品描述上限 127 字符，中文按字符算；留点余量给门店名
    DESCRIPTION_LIMIT = 100

    class << self
      def configured?
        Config.configured?
      end

      # 本地没有商户凭证时走桩：让订单链路能在开发环境跑通（建单、入队、商家端看到单），
      # 但绝不可能真的付款。生产环境缺配置会直接抛 NotConfigured，不会静默假成功。
      def stub_mode?
        !configured? && Rails.env.local?
      end

      # JSAPI 下单，返回 prepay_id
      def jsapi_prepay(order:, customer:)
        return stub_prepay_id(order) if stub_mode?
        raise NotConfigured if !configured?

        payload = {
          appid: Config.appid,
          mchid: Config.mchid,
          description: description_for(order),
          out_trade_no: order.order_no,
          # 和订单的 expire_at 保持一致：微信侧先过期，我们的 OrderSweepJob 再兜底
          time_expire: order.expire_at.iso8601,
          notify_url: Config.notify_url,
          amount: { total: order.total_amount, currency: "CNY" },
          payer: { openid: customer.openid }
        }

        response = request(:post, "/v3/pay/transactions/jsapi", payload.to_json)
        response[:prepay_id].presence ||
          raise(Error.new("WECHAT_PAY_NO_PREPAY_ID", "微信未返回预支付标识"))
      end

      # 小程序 wx.requestPayment 参数：服务端用商户私钥二次签名，前端不碰密钥
      def pay_params_for(prepay_id)
        timestamp = Time.current.to_i.to_s
        nonce = SecureRandom.hex(16)
        package = "prepay_id=#{prepay_id}"

        if stub_mode?
          return {
            timeStamp: timestamp, nonceStr: nonce, package: package,
            signType: "RSA", paySign: "DEV_STUB", mode: "stub"
          }
        end

        message = Signer.pay_message(appid: Config.appid, timestamp: timestamp,
                                     nonce: nonce, package: package)
        {
          timeStamp: timestamp, nonceStr: nonce, package: package,
          signType: "RSA", paySign: Signer.sign(message), mode: "live"
        }
      end

      def query(out_trade_no)
        return nil if stub_mode?

        request(:get, "/v3/pay/transactions/out-trade-no/#{out_trade_no}?mchid=#{Config.mchid}")
      end

      def close(out_trade_no)
        return true if stub_mode?

        request(:post, "/v3/pay/transactions/out-trade-no/#{out_trade_no}/close",
                { mchid: Config.mchid }.to_json)
        true
      end

      def refund(out_trade_no:, out_refund_no:, refund_amount:, total_amount:, reason: nil)
        return { out_refund_no: out_refund_no, status: "PROCESSING", stub: true } if stub_mode?

        payload = {
          out_trade_no: out_trade_no,
          out_refund_no: out_refund_no,
          reason: reason.presence,
          notify_url: Config.refund_notify_url,
          amount: { refund: refund_amount, total: total_amount, currency: "CNY" }
        }
        request(:post, "/v3/refund/domestic/refunds", payload.to_json)
      end

      def refund_query(out_refund_no)
        return nil if stub_mode?

        request(:get, "/v3/refund/domestic/refunds/#{out_refund_no}")
      end

      private
        def description_for(order)
          "校园点餐-#{order.shop.name}"[0, DESCRIPTION_LIMIT]
        end

        # 桩只保证链路可跑：prepay_id 带 dev 前缀，一眼能看出不是真单
        def stub_prepay_id(order)
          Rails.logger.info("微信支付未配置，JSAPI 下单走本地桩：order_no=#{order.order_no}（仅开发/测试环境）")
          "dev_#{order.order_no}"
        end

        def request(verb, path, body = nil)
          timestamp = Time.current.to_i.to_s
          nonce = SecureRandom.hex(16)
          message = Signer.api_message(verb: verb, path: path, timestamp: timestamp,
                                       nonce: nonce, body: body.to_s)

          headers = {
            "Authorization" => authorization(timestamp, nonce, message),
            "Accept" => "application/json",
            "Content-Type" => "application/json",
            # 微信要求带 UA，排查时可以据此区分调用方
            "User-Agent" => "campus-miniapp/1.0"
          }

          response = HTTParty.public_send(verb, "#{API_BASE}#{path}",
                                          headers: headers, body: body, timeout: TIMEOUT)
          parse(response)
        rescue HTTParty::Error, Timeout::Error, SocketError => e
          Rails.logger.error("微信支付请求失败 #{verb.upcase} #{path}：#{e.class}: #{e.message}")
          raise Error.new("WECHAT_PAY_UNAVAILABLE", "微信支付暂时不可用，请稍后重试")
        end

        def authorization(timestamp, nonce, message)
          %(WECHATPAY2-SHA256-RSA2048 mchid="#{Config.mchid}",) +
            %(nonce_str="#{nonce}",signature="#{Signer.sign(message)}",) +
            %(timestamp="#{timestamp}",serial_no="#{Config.serial_no}")
        end

        def parse(response)
          # 关单成功返回 204，没有响应体
          body = response.body.presence ? JSON.parse(response.body, symbolize_names: true) : {}

          if response.success?
            body
          else
            # 把微信的 code / message 透出来，日志里能直接定位是参数错还是证书错
            Rails.logger.error("微信支付接口报错：#{response.code} #{response.body}")
            raise Error.new(body[:code].presence || "WECHAT_PAY_#{response.code}",
                            body[:message].presence || "微信支付接口返回 #{response.code}")
          end
        rescue JSON::ParserError
          raise Error.new("WECHAT_PAY_BAD_RESPONSE", "微信支付返回内容无法解析")
        end
    end
  end
end
