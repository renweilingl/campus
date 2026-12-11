# 下单：校验 → 算价 → 扣库存 → 取餐号 → 建单 → 调起支付。
#
# 整条链路在一个事务里：JSAPI 下单拿不到 prepay_id 就回滚，库存一并回补，
# 不会出现"钱没收、库存却少了"的脏账。
# 事务里包 HTTP 调用会占着行锁，这是已知取舍——换来的是库存与预支付单的强一致；
# 微信侧接口超时设了 10s，最坏情况锁 10s，校园场景（同店并发出单几十笔）可接受。
module Orders
  class Create
    Result = Struct.new(:order, :pay_params, keyword_init: true)

    class << self
      def call(customer:, shop:, pickup_type:, items:, remark: nil,
               contact_name: nil, contact_phone: nil, address: nil)
        new(customer: customer, shop: shop, pickup_type: pickup_type, items: items,
            remark: remark, contact_name: contact_name, contact_phone: contact_phone,
            address: address).call
      end
    end

    def initialize(customer:, shop:, pickup_type:, items:, remark:, contact_name:,
                   contact_phone:, address:)
      @customer = customer
      @shop = shop
      @pickup_type = pickup_type
      @items = items
      @remark = remark
      @contact_name = contact_name
      @contact_phone = contact_phone
      @address = address
    end

    def call
      cart = Cart.call(shop: @shop, pickup_type: @pickup_type, items: @items)
      unless cart.orderable?
        raise OrderError.new(cart.reasons.first, code: "ORDER_NOT_AVAILABLE")
      end

      if @pickup_type == "delivery" && [ @contact_name, @contact_phone, @address ].any?(&:blank?)
        raise OrderError.new("配送单需要填写收货人、手机号和地址", code: "ADDRESS_REQUIRED")
      end

      order = nil
      pay_params = nil

      ActiveRecord::Base.transaction do
        order = create_order!(cart)
        cart.items.each { |item| create_item!(order, item) }
        cart.items.each { |item| deduct_stock!(item) }

        payment = order.payments.create!(
          out_trade_no: order.order_no,
          amount: order.total_amount,
          status: "pending"
        )

        # 拿不到 prepay_id 会抛异常 → 事务回滚 → 库存与订单一起撤销
        prepay_id = WechatPay::Client.jsapi_prepay(order: order, customer: @customer)
        payment.update!(prepay_id: prepay_id)
        pay_params = WechatPay::Client.pay_params_for(prepay_id)
      end

      # 事务提交后再挂超时关单；丢了也没关系，OrderSweepJob 每分钟兜底扫
      OrderExpireJob.set(wait_until: order.expire_at).perform_later(order.id)

      Result.new(order: order, pay_params: pay_params)
    end

    private
      def create_order!(cart)
        now = Time.current
        @shop.orders.create!(
          customer: @customer,
          order_no: OrderNumber.generate(now),
          # 取餐号只在该店当天唯一，走发号器行锁，不用 MAX+1
          pickup_no: ShopDailySequence.next_no!(@shop.id, now.to_date),
          pickup_type: @pickup_type,
          goods_amount: cart.goods_amount,
          packaging_fee: cart.packaging_fee,
          delivery_fee: cart.delivery_fee,
          discount_amount: cart.discount_amount,
          total_amount: cart.total_amount,
          contact_name: @contact_name,
          contact_phone: @contact_phone,
          address: @address,
          remark: @remark,
          expire_at: now + Order::PAYMENT_TTL
        )
      end

      def create_item!(order, item)
        order_item = order.order_items.create!(
          good: item[:good],
          good_spec_id: item[:spec]&.id,
          good_name: item[:good].name,
          good_image_url: item[:good].image_url,
          unit: item[:good].unit,
          spec_name: item[:spec]&.name,
          base_price: item[:base_price],
          flavors_amount: item[:flavors_amount],
          unit_price: item[:unit_price],
          quantity: item[:quantity],
          item_amount: item[:item_amount],
          flavor_summary: item[:flavor_summary].presence
        )

        # 口味快照：备餐按口味聚类、按行退款都依赖这些结构化数据
        item[:flavors].each do |flavor|
          order_item.order_item_flavors.create!(
            flavor_group_id: flavor.flavor_group_id,
            flavor_id: flavor.id,
            group_name: flavor.flavor_group.name,
            flavor_name: flavor.name,
            price: flavor.price
          )
        end
      end

      # 条件更新扣库存：不会超卖，也不需要分布式锁。
      # 影响行数为 0 说明库存被别人抢走了，整单回滚。
      def deduct_stock!(item)
        good = item[:good]
        affected = Good.where(id: good.id)
                       .where("stock >= ?", item[:quantity])
                       .update_all([ "stock = stock - ?", item[:quantity] ])

        return if affected.positive?

        raise OrderError.new("「#{good.name}」库存不足，请减少数量或换别的菜",
                             code: "STOCK_INSUFFICIENT")
      end
  end
end
