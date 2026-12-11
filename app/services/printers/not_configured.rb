module Printers
  # 凭证缺失 / 厂商未接入。这不是"打印失败"，是"还没配好"，
  # 所以单独一个类型，商家端文案也不一样。
  class NotConfigured < Error
    def initialize(message = "打印机未配置")
      super("PRINTER_NOT_CONFIGURED", message)
    end
  end
end
