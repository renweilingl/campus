# 飞蛾云打印：USER + UKEY + SN 三件套。
#
# UKEY 存在 printers.key，SN 存在 printers.code，账号 USER 放 extra_config["user"]。
# 签名是 sha1(user + UKEY + stime)，接口用表单而非 JSON。
#
# 注意：这段按飞蛾开放平台公开的参数写，没有真机凭证时无法端到端验证；
# 上线前需用一台真机跑「重新打印」，ret != 0 时真实 msg 会记进 print_jobs.last_error。
module Printers
  class Feie < Base
    ENDPOINT = "http://api.feieyun.cn/Api/Open/".freeze

    def print(content)
      user = config_value("user")
      raise NotConfigured, "飞蛾打印机缺少账号（extra_config.user）" if user.blank?

      stime = Time.current.to_i.to_s
      response = HTTParty.post(ENDPOINT, body: {
        user: user,
        stime: stime,
        sig: Digest::SHA1.hexdigest("#{user}#{@printer.key}#{stime}"),
        apiname: "Open_printMsg",
        sn: @printer.code,
        content: content,
        times: 1
      }, timeout: 10)

      body = parse(response.body)
      unless body["ret"].to_i.zero?
        raise Error.new("PRINTER_#{body['ret']}", body["msg"].presence || "打印失败")
      end

      { "ret" => body["ret"], "msg" => body["msg"], "data" => body["data"] }
    rescue HTTParty::Error, Timeout::Error, SocketError => e
      raise Error.new("PRINTER_UNAVAILABLE", "打印机连接失败：#{e.class}")
    end

    private
      def parse(raw)
        JSON.parse(raw)
      rescue JSON::ParserError
        raise Error.new("PRINTER_BAD_RESPONSE", "打印机返回内容无法解析")
      end
  end
end
