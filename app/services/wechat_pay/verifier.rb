module WechatPay
  # 回调验签。
  #
  # 必须用「原始 body 字符串」算签名串：Rails 里如果先 params 解析再 to_json，
  # 字段顺序和空格都会变，验签必失败。原始体由 RawBodyCapture 中间件提前截好。
  class Verifier
    # 微信要求 5 分钟内的时间戳，超出按重放攻击拒掉
    MAX_SKEW = 5.minutes.to_i

    class << self
      # headers 传 Rack 的 env 或普通 Hash 都行，键名大小写不敏感
      def valid?(raw_body, headers)
        return false unless Config.configured? || Config.public_key_configured?

        timestamp = header(headers, "Wechatpay-Timestamp")
        nonce = header(headers, "Wechatpay-Nonce")
        signature = header(headers, "Wechatpay-Signature")
        serial = header(headers, "Wechatpay-Serial")

        return false if timestamp.blank? || nonce.blank? || signature.blank?
        return false if (Time.current.to_i - timestamp.to_i).abs > MAX_SKEW

        message = Signer.notify_message(timestamp: timestamp, nonce: nonce, body: raw_body)
        Signer.verify(message, signature, serial: serial)
      end

      private
        def header(headers, name)
          headers[name] || headers[name.downcase] ||
            headers["HTTP_#{name.upcase.tr('-', '_')}"]
        end
    end
  end
end
