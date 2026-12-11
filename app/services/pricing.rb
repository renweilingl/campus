# 定价：全站唯一的金额算法。
#
# 前端只传 good_id / spec_id / flavor_ids / quantity，永远不传价格。
# 试算（/cart/quote）和下单（/orders）都调用这里，保证「看到的价 = 付的价」。
class Pricing
  Result = Struct.new(:items, :goods_amount, :packaging_fee, :delivery_fee,
                      :discount_amount, :total_amount, keyword_init: true)

  MAX_QUANTITY = 99
  MAX_LINES = 50

  class << self
    def call(shop:, pickup_type:, items:)
      new(shop: shop, pickup_type: pickup_type, items: items).call
    end
  end

  def initialize(shop:, pickup_type:, items:)
    @shop = shop
    @pickup_type = pickup_type
    @items = Array(items)
  end

  def call
    raise OrderError.new("购物车是空的", code: "CART_EMPTY") if @items.empty?
    if @items.size > MAX_LINES
      raise OrderError.new("一单最多 #{MAX_LINES} 种商品", code: "CART_TOO_MANY_LINES")
    end

    priced = @items.map { |raw| price_item(raw) }
    goods_amount = priced.sum { |item| item[:item_amount] }
    # 打包费按单收一次（shops.packaging_fee 是单值字段）
    packaging_fee = @shop.packaging_fee
    delivery_fee = @pickup_type == "delivery" ? @shop.delivery_fee : 0
    # 优惠本期恒 0，字段先留着，接优惠券时只改这一行
    discount_amount = 0

    Result.new(
      items: priced,
      goods_amount: goods_amount,
      packaging_fee: packaging_fee,
      delivery_fee: delivery_fee,
      discount_amount: discount_amount,
      total_amount: goods_amount + packaging_fee + delivery_fee - discount_amount
    )
  end

  private
    def price_item(raw)
      quantity = raw[:quantity].to_i
      unless quantity.between?(1, MAX_QUANTITY)
        raise OrderError.new("数量需在 1–#{MAX_QUANTITY} 之间", code: "QUANTITY_INVALID")
      end

      good = @shop.goods.includes(:category, flavor_groups: :flavors).find_by(id: raw[:good_id])
      raise OrderError.new("菜品不存在或不属于本店", code: "GOOD_NOT_FOUND") if good.nil?
      raise OrderError.new("「#{good.name}」已下架", code: "GOOD_OFF_SALE") unless good.on_sale?
      if good.category.nil? || !good.category.visible?
        raise OrderError.new("「#{good.name}」所在分类已隐藏", code: "CATEGORY_HIDDEN")
      end

      spec = pick_spec(good, raw[:spec_id])
      base_price = spec&.price || good.price
      flavors = pick_flavors(good, Array(raw[:flavor_ids]))
      flavors_amount = flavors.sum(&:price)
      unit_price = base_price + flavors_amount

      {
        good: good,
        spec: spec,
        flavors: flavors,
        quantity: quantity,
        base_price: base_price,
        flavors_amount: flavors_amount,
        unit_price: unit_price,
        item_amount: unit_price * quantity,
        flavor_summary: flavors.map(&:name).join("·")
      }
    end

    def pick_spec(good, spec_id)
      return if spec_id.blank?

      good.specs.find_by(id: spec_id) ||
        raise(OrderError.new("「#{good.name}」的规格不存在", code: "SPEC_NOT_FOUND"))
    end

    # 校验口味归属 + 分组必选/上限，同时算出加价
    def pick_flavors(good, flavor_ids)
      ids = flavor_ids.map(&:to_i).uniq
      # 注意：这里不能在 ids 为空时提前 return——必选分组（min_select>0）
      # 恰恰要靠「一个都没选」才触发校验，提前返回等于让客户端不传
      # flavor_ids 就绕过必选口味，等于把校验关掉
      chosen = []
      good.flavor_groups.each do |group|
        picked = group.flavors.select { |flavor| ids.include?(flavor.id) }
        next if picked.empty? && group.min_select.to_i.zero?

        if picked.size < group.min_select.to_i
          raise OrderError.new("「#{group.name}」至少选 #{group.min_select} 项", code: "FLAVOR_REQUIRED")
        end
        if group.max_select.to_i.positive? && picked.size > group.max_select.to_i
          raise OrderError.new("「#{group.name}」最多选 #{group.max_select} 项", code: "FLAVOR_TOO_MANY")
        end

        chosen.concat(picked)
      end

      # 传了不属于本菜品的口味 id：数量对不上就直接拒，不去猜用户想选什么
      if chosen.size != ids.size
        raise OrderError.new("所选口味与「#{good.name}」不匹配", code: "FLAVOR_MISMATCH")
      end

      chosen
    end
end
