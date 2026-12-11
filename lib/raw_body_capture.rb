# 微信支付回调的原始报文截取。
#
# 验签必须用「原始 body 字符串」：Rails 里先 params 解析再 to_json，
# 字段顺序和空格都会变，签名必然对不上。Grape 会在进入接口前把 body 解析掉，
# 所以这里在中间件层先把原始体存一份，并用 StringIO 还原 rack.input，
# 下游照常解析参数，互不影响。
class RawBodyCapture
  PATHS = %w[
    /api/v1/payments/wechat/notify
    /api/v1/refunds/wechat/notify
  ].freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    if PATHS.include?(env["PATH_INFO"]) && env["REQUEST_METHOD"] == "POST"
      input = env["rack.input"]
      body = input.read
      # Rack 3 不保证 rack.input 可 rewind，所以直接换一个可重读的
      env["RAW_POST_DATA"] = body
      env["rack.input"] = StringIO.new(body)
    end

    @app.call(env)
  end
end
