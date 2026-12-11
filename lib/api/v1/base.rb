module API
  module V1
    # 只放公共配置和 helpers，不含路由。
    #
    # 各资源类通过 `class Auth < Base` 继承这里的 format / version / helpers / rescue_from
    # ——不能靠 `mount` 拿：Grape 的 helpers 挂在各自类上，mount 进来不会带过去。
    class Base < Grape::API
      format :json
      content_type :json, "application/json; charset=utf-8"

      # 挂在 /api 下，这里再声明版本，最终路径是 /api/v1/*
      version "v1", using: :path

      helpers do
        def current_customer
          return @current_customer if defined?(@current_customer)

          @current_customer = CustomerToken.verify(bearer_token)
        end

        def authenticate!
          error!({ code: "UNAUTHORIZED", message: "请先登录" }, 401) if current_customer.nil?
        end

        # 直接读 Rack env：Grape 的 header[...] 在不同版本里对请求头的映射不一致，
        # 而 HTTP_AUTHORIZATION / HTTP_X_STORE_CODE 是 Rack 规范化后的固定键。
        def bearer_token
          env["HTTP_AUTHORIZATION"].to_s[/\ABearer\s+(.+)\z/, 1]
        end

        def store_code_header
          env["HTTP_X_STORE_CODE"].presence
        end

        # 一个门店一个码：小程序扫码进来带 store_code（或放请求头），
        # 所有菜单/下单请求都先过这层，别让前端传 shop_id 直接猜别人家门店。
        def resolved_shop
          return @resolved_shop if defined?(@resolved_shop)

          code = params[:store_code].presence || store_code_header
          error!({ code: "STORE_CODE_REQUIRED", message: "缺少门店标识" }, 422) if code.blank?

          @resolved_shop = ::Shop.find_by(store_code: code)
          error!({ code: "SHOP_NOT_FOUND", message: "门店不存在或已下线" }, 404) if @resolved_shop.nil?

          @resolved_shop
        end
      end

      # 参数校验失败时给出可直接 toast 的中文，而不是 Grape 默认的英文串
      rescue_from Grape::Exceptions::ValidationErrors do |e|
        error!({ code: "INVALID_PARAMS", message: e.full_messages.first || "参数不合法" }, 422)
      end

      rescue_from Wechat::Error do |e|
        error!({ code: e.code, message: e.message }, 422)
      end

      # 下单链路的业务拒绝（下架、库存不足、起送价…）：422 + 可直接 toast 的中文
      rescue_from ::OrderError do |e|
        error!({ code: e.code, message: e.message }, 422)
      end

      # 微信支付侧的错误是上游不可用，不是用户的错，所以 502 而不是 422
      rescue_from ::WechatPay::Error do |e|
        error!({ code: e.code, message: e.message }, 502)
      end

      # 兜底：未预期的异常不把堆栈和内部信息吐给客户端，真实原因进日志
      rescue_from :all do |e|
        Rails.logger.error("API 异常：#{e.class}: #{e.message}\n#{Array(e.backtrace).first(10).join("\n")}")
        error!({ code: "INTERNAL_ERROR", message: "服务暂时不可用，请稍后重试" }, 500)
      end
    end
  end
end
