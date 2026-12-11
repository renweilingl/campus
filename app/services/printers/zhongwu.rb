module Printers
  # 中午云打印：设备协议与飞蛾不同，接入参数还没拿到。
  # 如实报"未接入"，让商家在打印记录里看到明确原因，而不是假装出票成功。
  class Zhongwu < Base
    def print(_content)
      raise NotConfigured, "中午云打印尚未接入，请先用飞蛾设备或到店手动出票"
    end
  end
end
