module Printers
  # 厂商适配的公共部分：只管把 printer 和 extra_config 取出来。
  class Base
    def initialize(printer)
      @printer = printer
    end

    private
      def config_value(key)
        (@printer.extra_config || {})[key]
      end
  end
end
