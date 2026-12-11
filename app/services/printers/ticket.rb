# 小票内容。
#
# 纯文本：飞蛾/中午都接受文本（中间用 <BR> 或直接换行），不锁死在某一家的模板语法里。
# 打印机宽度按 32 个汉字算，长菜名截断而不是换行——换行会把"×2"挤到下一行，
# 店员扫一眼容易看错数量。
module Printers
  class Ticket
    WIDTH = 32
    DIVIDER = ("-" * WIDTH).freeze

    def initialize(order)
      @order = order
    end

    def render
      lines = []
      lines << center(@order.shop.name)
      lines << DIVIDER
      lines << "取餐号：#{@order.pickup_label}"
      lines << "#{@order.pickup_type_label}　#{@order.created_at.strftime('%m-%d %H:%M')}"
      lines << DIVIDER

      @order.order_items.each do |item|
        lines << truncate("#{item.good_name}#{"(#{item.spec_name})" if item.spec_name.present?}")
        lines << truncate("  #{item.flavor_text}") if item.flavor_text.present?
        lines << amount_line("  #{yuan(item.unit_price)} × #{item.quantity}", yuan(item.item_amount))
      end

      lines << DIVIDER
      lines << amount_line("商品小计", yuan(@order.goods_amount))
      lines << amount_line("打包费", yuan(@order.packaging_fee)) if @order.packaging_fee.positive?
      lines << amount_line("配送费", yuan(@order.delivery_fee)) if @order.delivery_fee.positive?
      lines << amount_line("合计", yuan(@order.total_amount))
      lines << DIVIDER
      lines << truncate("备注：#{@order.remark}") if @order.remark.present?
      if @order.address.present?
        lines << truncate("送至：#{@order.address}")
        lines << truncate("联系：#{@order.contact_name} #{@order.contact_phone}")
      end
      lines << DIVIDER
      lines << "订单号 #{@order.order_no}"
      lines << "顾客下单，请按号出餐"
      lines.join("\n")
    end

    private
      def center(text)
        padding = [ (WIDTH - display_width(text)) / 2, 0 ].max
        (" " * padding) + text
      end

      # 左标签 + 右金额：小票上对齐看金额，比纯左对齐好核对
      def amount_line(label, amount)
        space = [ WIDTH - display_width(label) - display_width(amount), 1 ].max
        "#{label}#{' ' * space}#{amount}"
      end

      # 中文按 2 个字符宽算；截断时留 1 位给省略号
      def truncate(text)
        return text if display_width(text) <= WIDTH

        result = +""
        text.each_char do |char|
          break if display_width(result + char) > WIDTH - 2

          result << char
        end
        "#{result}.."
      end

      def display_width(text)
        text.each_char.sum { |char| char.bytesize > 1 ? 2 : 1 }
      end

      def yuan(cents)
        format("%.2f", cents / 100.0)
      end
  end
end
