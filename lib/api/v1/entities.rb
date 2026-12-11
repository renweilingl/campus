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
    end
  end
end
