# 打印机适配的总入口。
#
# 各家设备、鉴权、返回体都不一样，但上层只有 print(content) 一个动作，
# 所以按 brand 选一个 provider 就够了，不给 PrintOrderJob 写厂商分支。
# 厂商差异字段放 printers.extra_config，别再为每家加一列。
module Printers
  class << self
    # 传整台打印机而不是 brand 字符串：provider 要读 code / key / extra_config
    def for(printer)
      case printer.brand.to_s
      when "feie" then Feie.new(printer)
      when "zhongwu" then Zhongwu.new(printer)
      else raise NotConfigured, "不支持的打印机品牌：#{printer.brand}"
      end
    end
  end
end
