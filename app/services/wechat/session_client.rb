module Wechat
  # 小程序登录：用 wx.login 拿到的 code 换 openid。
  #
  # 注意 session_key 不落库——它只在解密手机号 / 校验数据签名的那一刻有用，
  # 存在库里等于给整站加了一个长期有效的解密密钥。
  class SessionClient
    ENDPOINT = "https://api.weixin.qq.com/sns/jscode2session"

    Session = Struct.new(:openid, :unionid, :session_key, keyword_init: true)

    # 微信文档里这几种错误在真实场景最常见，给中文文案，避免前端弹 "errcode 40029"
    ERROR_MESSAGES = {
      40029 => "登录凭证无效，请重试",
      40163 => "登录凭证已使用，请重试",
      45011 => "登录过于频繁，请稍后再试",
      40226 => "当前账号存在风险，暂时无法登录"
    }.freeze

    class << self
      def call(code)
        raise Error.new("CODE_REQUIRED", "缺少登录凭证") if code.blank?

        appid = ENV["WECHAT_APPID"]
        secret = ENV["WECHAT_SECRET"]

        # 本地开发和测试没有真实 AppID：用 code 派生一个稳定的假 openid。
        # 生产环境走不到这里（凭证缺失会在下面直接报配置错误），不会出现"假登录"。
        if Rails.env.local? && (appid.blank? || secret.blank?)
          return fake_session(code)
        end

        raise Error.new("WECHAT_NOT_CONFIGURED", "微信登录未配置") if appid.blank? || secret.blank?

        body = request(appid, secret, code)
        if body["errcode"].present? && body["errcode"].to_i != 0
          raise Error.new("WECHAT_#{body['errcode']}",
                          ERROR_MESSAGES.fetch(body["errcode"].to_i, "微信登录失败，请重试"))
        end
        raise Error.new("WECHAT_EMPTY", "微信未返回用户标识") if body["openid"].blank?

        Session.new(openid: body["openid"], unionid: body["unionid"], session_key: body["session_key"])
      end

      private
        def request(appid, secret, code)
          response = HTTParty.get(ENDPOINT, query: {
            appid: appid,
            secret: secret,
            js_code: code,
            grant_type: "authorization_code"
          }, timeout: 5)

          JSON.parse(response.body)
        rescue HTTParty::Error, JSON::ParserError, Timeout::Error, SocketError => e
          Rails.logger.warn("微信 code2session 请求失败：#{e.class}: #{e.message}")
          raise Error.new("WECHAT_UNAVAILABLE", "微信服务暂时不可用，请稍后重试")
        end

        # 同一个 code 对应同一个账号，方便本地反复联调时不至于每次都多出个新顾客
        def fake_session(code)
          Rails.logger.info("微信登录走本地桩：openid 由 code 派生，仅开发/测试环境生效")
          Session.new(openid: "dev_#{Digest::SHA256.hexdigest(code)[0, 24]}", unionid: nil, session_key: nil)
        end
    end
  end
end
