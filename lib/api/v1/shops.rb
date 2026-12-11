module API
  module V1
    class Shops < Base
      format :json

      desc "门店公开信息与当前营业状态"
      params do
        optional :store_code, type: String, desc: "门店编码；也可放 X-Store-Code 请求头"
      end
      get :shops do
        present :shop, resolved_shop, with: API::V1::Entities::Shop
      end
    end
  end
end
