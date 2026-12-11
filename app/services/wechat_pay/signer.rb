module WechatPay
  # 三处签名用的是同一把私钥、同一套 SHA256-RSA，但签名串构造完全不同：
  #
  #   ① 调 APIv3：方法\nURL\n时间戳\n随机串\n请求体\n
  #   ② 小程序调起支付：appId\n时间戳\n随机串\npackage\n
  #   ③ 回调验签：timestamp\nnonce\n原始body\n
  #
  # 每处都保留行尾的 \n，少一个就直接"签名错误"。
  class Signer
    class << self
      def sign(message)
        key = Config.private_key
        Base64.strict_encode64(key.sign(OpenSSL::Digest.new("SHA256"), message))
      end

      def api_message(verb:, path:, timestamp:, nonce:, body:)
        [ verb.to_s.upcase, path, timestamp, nonce, body.to_s, "" ].join("\n")
      end

      def pay_message(appid:, timestamp:, nonce:, package:)
        [ appid, timestamp, nonce, package, "" ].join("\n")
      end

      def notify_message(timestamp:, nonce:, body:)
        [ timestamp, nonce, body.to_s, "" ].join("\n")
      end

      # 任何异常都当验签失败处理：宁可让微信重试，也不能把伪造回调放进来
      def verify(message, signature, serial: nil)
        return false if signature.blank?

        if serial.present? && Config.public_key_id.present? && serial != Config.public_key_id
          Rails.logger.warn("微信支付回调公钥 ID 不匹配：收到 #{serial}，期望 #{Config.public_key_id}")
          return false
        end

        Config.public_key.verify(OpenSSL::Digest.new("SHA256"),
                                 Base64.strict_decode64(signature), message)
      rescue StandardError => e
        Rails.logger.warn("微信支付验签异常：#{e.class}: #{e.message}")
        false
      end
    end
  end
end
