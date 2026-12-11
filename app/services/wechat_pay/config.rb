module WechatPay
  # 凭证读取。
  #
  # 一律从 ENV 取，不落库、不进代码库：私钥进 .kamal/secrets 或密码管理器。
  # 与 Wechat::SessionClient 用同一个 WECHAT_APPID——小程序和支付商户号必须已绑定，
  # 否则 JSAPI 下单会直接报 "appid 与 mchid 不匹配"。
  class Config
    class << self
      def appid
        ENV["WECHAT_APPID"].presence
      end

      def mchid
        ENV["WECHAT_PAY_MCHID"].presence
      end

      def serial_no
        ENV["WECHAT_PAY_SERIAL_NO"].presence
      end

      def api_v3_key
        ENV["WECHAT_PAY_APIV3_KEY"].presence
      end

      def notify_url
        ENV["WECHAT_PAY_NOTIFY_URL"].presence
      end

      def refund_notify_url
        ENV["WECHAT_PAY_REFUND_NOTIFY_URL"].presence || notify_url
      end

      # 微信支付公钥 ID（公钥模式下回调的 Wechatpay-Serial 就是它）
      def public_key_id
        ENV["WECHAT_PAY_PUBLIC_KEY_ID"].presence
      end

      # 五项全齐才算可用。缺任何一项都不去调微信——调了也是签名错误，
      # 不如直接告诉调用方"未配置"，日志里一眼能看出是配置问题而不是代码问题。
      def configured?
        [ appid, mchid, serial_no, api_v3_key, notify_url ].all?(&:present?) &&
          private_key_pem.present?
      end

      # 调 APIv3 用的商户私钥（apiclient_key.pem）
      def private_key
        pem = private_key_pem
        raise NotConfigured, "微信支付商户私钥未配置" if pem.blank?

        OpenSSL::PKey::RSA.new(pem)
      end

      # 验回调用的微信支付公钥；没配公钥时退回平台证书（老商户模式）
      def public_key
        pem = read_pem("WECHAT_PAY_PUBLIC_KEY", "WECHAT_PAY_PUBLIC_KEY_PATH")
        if pem.blank?
          cert_pem = read_pem("WECHAT_PAY_PLATFORM_CERT", "WECHAT_PAY_PLATFORM_CERT_PATH")
          return OpenSSL::X509::Certificate.new(cert_pem).public_key if cert_pem.present?
        end
        raise NotConfigured, "微信支付公钥未配置" if pem.blank?

        # 公钥文件可能是 PEM 公钥，也可能是 X.509 证书，两种都接住
        begin
          OpenSSL::PKey::RSA.new(pem)
        rescue OpenSSL::PKey::PKeyError
          OpenSSL::X509::Certificate.new(pem).public_key
        end
      end

      def public_key_configured?
        read_pem("WECHAT_PAY_PUBLIC_KEY", "WECHAT_PAY_PUBLIC_KEY_PATH").present? ||
          read_pem("WECHAT_PAY_PLATFORM_CERT", "WECHAT_PAY_PLATFORM_CERT_PATH").present?
      end

      private
        def private_key_pem
          read_pem("WECHAT_PAY_PRIVATE_KEY", "WECHAT_PAY_PRIVATE_KEY_PATH")
        end

        # 支持两种给法：直接贴 PEM（换行写成 \n 也能认），或给文件路径。
        # 生产用路径（挂 Kamal secret 文件），本地调试偶尔贴 PEM 更方便。
        def read_pem(inline_key, path_key)
          inline = ENV[inline_key].presence
          return inline.gsub("\\n", "\n") if inline.present?

          path = ENV[path_key].presence
          return if path.blank?

          File.exist?(path) ? File.read(path) : nil
        end
    end
  end
end
