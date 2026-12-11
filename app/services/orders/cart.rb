# 下单条件检查 + 金额计算。
#
# Pricing 只算钱，这里判断"这单能不能成"：门店开关、营业时段、必点菜品、
# 配送起送价、库存。试算接口用它的 reasons 给前端解释原因，下单接口用同一份
# 结果拦截——两处口径必须一致，否则会出现"试算能下单、下单报错"。
module Orders
  class Cart
    Result = Struct.new(:pricing, :reasons, keyword_init: true) do
      def orderable?
        reasons.empty?
      end

      def items
        pricing.items
      end

      def goods_amount
        pricing.goods_amount
      end

      def packaging_fee
        pricing.packaging_fee
      end

      def delivery_fee
        pricing.delivery_fee
      end

      def discount_amount
        pricing.discount_amount
      end

      def total_amount
        pricing.total_amount
      end
    end

    class << self
      def call(shop:, pickup_type:, items:, at: Time.current)
        new(shop: shop, pickup_type: pickup_type, items: items, at: at).call
      end
    end

    def initialize(shop:, pickup_type:, items:, at:)
      @shop = shop
      @pickup_type = pickup_type
      @items = items
      @at = at
    end

    def call
      # 菜品级问题（下架、规格不存在、口味不匹配、数量越界）直接抛错，没有"部分可下单"这回事
      pricing = Pricing.call(shop: @shop, pickup_type: @pickup_type, items: @items)
      Result.new(pricing: pricing, reasons: reasons_for(pricing))
    end

    private
      def reasons_for(pricing)
        reasons = []
        reasons << "门店已打烊" unless @shop.status
        reasons << "当前不在营业时间" if @shop.status && !@shop.open_now?(@at)

        missing = missing_must_order_names(pricing.items)
        reasons << "必点菜品「#{missing.first}」还没加入" if missing.any?

        if @pickup_type == "delivery"
          gap = @shop.mini_fee - pricing.goods_amount
          if gap.positive?
            reasons << "配送需满 ¥#{yuan(@shop.mini_fee)} 起送，还差 ¥#{yuan(gap)}"
          end
        end

        stock_reasons(pricing.items).each { |reason| reasons << reason }
        reasons
      end

      # 必点菜品：分类标了必点，或菜品自身标了必点。只看在售的——
      # 已经下架的必点菜不该把顾客堵死在结算页。
      def missing_must_order_names(items)
        in_cart = items.map { |item| item[:good].id }
        required = @shop.goods.where(on_sale: true, must_order: true).pluck(:id)
        required |= @shop.goods.where(on_sale: true)
                           .joins(:category)
                           .where(categories: { must_order: true })
                           .pluck(:id)
        missing_ids = required - in_cart
        return [] if missing_ids.empty?

        names = Good.where(id: missing_ids).order(:id).pluck(:name)
        # 只报第一个，前端一行提示放不下更多
        names
      end

      # 软检查：真正扣减在 Orders::Create 里用条件更新做（那里才是并发安全的那一道）
      def stock_reasons(items)
        items.filter_map do |item|
          good = item[:good]
          next if good.stock >= item[:quantity]

          "「#{good.name}」库存不足，仅剩 #{good.stock} #{good.unit}"
        end
      end

      def yuan(cents)
        format("%.2f", cents / 100.0)
      end
  end
end
