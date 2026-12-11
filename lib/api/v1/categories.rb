module API
  module V1
    class Categories < Base
      format :json

      desc "门店菜单：可见分类 + 在售菜品 + 规格 + 口味"
      params do
        optional :store_code, type: String, desc: "门店编码；也可放 X-Store-Code 请求头"
      end
      get :categories do
        # 一次预加载到口味层级，避免「分类 → 菜品 → 规格/分组 → 口味」的四层 N+1
        categories = resolved_shop
          .categories
          .where(visible: true)
          .order(recommend: :desc, id: :asc)
          .includes(on_sale_goods: [ :specs, { flavor_groups: :flavors } ])

        # 没有在售菜品的分类不进菜单：小程序里点进去一片空白比不显示更糟
        present :categories, categories.select { |category| category.on_sale_goods.any? },
                with: API::V1::Entities::Category
      end
    end
  end
end
