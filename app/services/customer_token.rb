# 顾客端 JWT。
#
# 小程序不擅长处理 Cookie，所以不用 Rails session，改签一个短 token 放 Authorization 头。
# payload 里只放 customer_id：绝不放 openid（前端拿到就等于把账号标识交出去了）、
# 不放手机号（token 会进日志和 storage）。
class CustomerToken
  ALGORITHM = "HS256"
  TTL = 7.days

  class << self
    def issue(customer)
      now = Time.current
      JWT.encode({ sub: customer.id, iat: now.to_i, exp: (now + TTL).to_i }, secret, ALGORITHM)
    end

    # 返回值一定是启用状态的顾客；被拉黑或已删除都当作未登录
    def verify(token)
      return nil if token.blank?

      payload, = JWT.decode(token, secret, true, algorithm: ALGORITHM)
      Customer.enabled.find_by(id: payload["sub"])
    rescue JWT::DecodeError
      # 包含过期、签名错、格式错——对外一律表现为"请重新登录"
      nil
    end

    private
      def secret
        Rails.application.secret_key_base
      end
  end
end
