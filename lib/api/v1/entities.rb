module API
  module V1
    # 只暴露小程序需要的字段：openid、unionid、session_key 一律不出网关。
    module Entities
      class Customer < Grape::Entity
        expose :id
        expose :nickname
        expose :avatar_url
        expose :phone
        expose(:display_name) { |customer| customer.display_name }
      end

      class Spec < Grape::Entity
        expose :id
        expose :name
        expose :price
        expose :recommend
      end

      class Flavor < Grape::Entity
        expose :id
        expose :name
        expose :price
        expose :recommend
      end

      class FlavorGroup < Grape::Entity
        expose :id
        expose :name
        expose :multi_select
        expose :min_select
        expose :max_select
        expose :recommend
        expose :flavors, using: Flavor
      end

      class Good < Grape::Entity
        expose :id
        expose :name
        expose :price
        expose :unit
        expose :stock
        expose :recommend
        expose :must_order
        expose :on_sale
        # 完整可访问地址；没配 OSS 凭证时为 nil，前端显示占位图
        expose(:image_url) { |good| good.image_display_url }
        # 顺序由关联上的默认排序保证（见 Good#specs / #flavor_groups），
        # 这里不再用 block + using 组合——grape-entity 两者连用行为不可靠
        expose :specs, using: Spec
        expose :flavor_groups, using: FlavorGroup
      end

      class Category < Grape::Entity
        expose :id
        expose :name
        expose :recommend
        expose :must_order
        expose :on_sale_goods, as: :goods, using: Good
      end

      class Shop < Grape::Entity
        expose :id
        expose :name
        expose :description
        expose :contact_phone
        expose :store_code
        expose :delivery_fee
        expose :mini_fee
        expose :packaging_fee
        expose :delivery_time
        expose :status
        # 下单页要据此屏蔽"去结算"，前端不用自己算营业时段
        expose(:open_now) { |shop| shop.open_now? }
      end

      # 订单侧只暴露小程序要渲染的字段：内部 id 给了无害，但门店/顾客归属不再下发。
      # 金额一律整数分，前端除以 100 展示。
      class OrderItemFlavor < Grape::Entity
        expose :group_name
        expose :flavor_name
        expose :price
      end

      class OrderItem < Grape::Entity
        expose :id
        expose :good_id
        expose :good_name
        expose :spec_name
        expose :unit
        expose :quantity
        expose :unit_price
        expose :item_amount
        expose :flavor_summary
        expose(:flavor_text) { |item| item.flavor_text }
        expose :order_item_flavors, as: :flavors, using: OrderItemFlavor
      end

      class Order < Grape::Entity
        expose :id
        expose :order_no
        expose :pickup_no
        expose :pickup_label
        expose :status
        expose(:status_label) { |order| order.status_label }
        expose :pickup_type
        expose(:pickup_type_label) { |order| order.pickup_type_label }
        expose :goods_amount
        expose :packaging_fee
        expose :delivery_fee
        expose :discount_amount
        expose :total_amount
        expose :remark
        expose :contact_name
        expose :contact_phone
        expose :address
        expose :created_at
        expose :paid_at
        expose :expire_at
        expose :order_items, as: :items, using: OrderItem
      end
    end
  end
end
