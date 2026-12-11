module API
  module V1
    # 路由入口：config/routes.rb 只挂这一个，其余资源在这里汇总。
    # 单独一层是因为 Base 要被子类继承，而子类又要在 Base 里 mount——写在一个类里会循环依赖。
    class Root < Base
      mount API::V1::Auth
      mount API::V1::Shops
      mount API::V1::Categories
      mount API::V1::Me
      mount API::V1::Orders
      mount API::V1::Payments
      mount API::V1::Refunds

      # 兜底 404 返回 JSON，别让小程序拿到 Rails 的 HTML 错误页
      route :any, "*path" do
        error!({ code: "NOT_FOUND", message: "接口不存在" }, 404)
      end
    end
  end
end
