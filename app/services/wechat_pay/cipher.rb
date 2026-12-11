module WechatPay
  # 回调解密：AES-256-GCM，key 是 APIv3 密钥（32 字节），
  # nonce / associated_data 由微信在 resource 里给出，auth_tag 是密文的最后 16 字节。
  module Cipher
    TAG_LENGTH = 16

    class << self
      def decrypt(resource)
        key = Config.api_v3_key
        raise NotConfigured, "微信支付 APIv3 密钥未配置" if key.blank?
        raise Error.new("WECHAT_PAY_BAD_RESOURCE", "回调报文缺少密文字段") if resource.blank?

        raw = Base64.strict_decode64(resource["ciphertext"].to_s)
        cipher = OpenSSL::Cipher.new("aes-256-gcm").decrypt
        cipher.key = key
        cipher.iv = resource["nonce"].to_s
        cipher.auth_tag = raw[-TAG_LENGTH, TAG_LENGTH]
        cipher.auth_data = resource["associated_data"].to_s
        plain = cipher.update(raw[0...-TAG_LENGTH]) + cipher.final

        JSON.parse(plain)
      rescue OpenSSL::Cipher::CipherError
        # tag 对不上说明报文被改过或密钥不对，一律拒绝
        raise SignatureError, "回调报文解密失败"
      end
    end
  end
end
