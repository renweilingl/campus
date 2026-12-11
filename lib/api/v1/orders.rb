module API
  module V1
    class Orders < Base
      format :json

      helpers do
        def normalized_items
          Array(params[:items]).map do |item|
            {
              good_id: item[:good_id].to_i,
              spec_id: item[:spec_id],
              flavor_ids: Array(item[:flavor_ids]).map(&:to_i),
              quantity: item[:quantity].to_i
            }
          end
        end

        def cart_result
          ::Orders::Cart.call(
            shop: resolved_shop,
            pickup_type: params[:pickup_type],
            items: normalized_items
          )
        end
      end

      namespace :cart do
        desc "试算：返回金额明细，以及当前不能下单的原因"
        params do
          optional :store_code, type: String, desc: "门店编码；也可放 X-Store-Code 请求头"
          requires :pickup_type, type: String, values: %w[pickup delivery]
          requires :items, type: Array do
            requires :good_id, type: Integer
            optional :spec_id, type: Integer
            optional :flavor_ids, type: Array[Integer]
            requires :quantity, type: Integer
          end
        end
        post :quote do
          cart = cart_result

          {
            quote: {
              goods_amount: cart.goods_amount,
              packaging_fee: cart.packaging_fee,
              delivery_fee: cart.delivery_fee,
              discount_amount: cart.discount_amount,
              total_amount: cart.total_amount,
              orderable: cart.orderable?,
              # 前端直接 toast 第一条；多条时也要能全部展示（比如既打烊又缺货）
              reasons: cart.reasons,
              items: cart.items.map do |item|
                {
                  good_id: item[:good].id,
                  good_name: item[:good].name,
                  spec_name: item[:spec]&.name,
                  unit: item[:good].unit,
                  quantity: item[:quantity],
                  unit_price: item[:unit_price],
                  item_amount: item[:item_amount],
                  flavor_summary: item[:flavor_summary]
                }
              end
            }
          }
        end
      end

      desc "下单：服务端算价、扣库存、取餐号，返回调起支付所需参数"
      params do
        optional :store_code, type: String
        requires :pickup_type, type: String, values: %w[pickup delivery]
        requires :items, type: Array do
          requires :good_id, type: Integer
          optional :spec_id, type: Integer
          optional :flavor_ids, type: Array[Integer]
          requires :quantity, type: Integer
        end
        optional :remark, type: String, length: { maximum: 200 }
        optional :contact_name, type: String
        optional :contact_phone, type: String
        optional :address, type: String
      end
      post :orders do
        authenticate!

        result = ::Orders::Create.call(
          customer: current_customer,
          shop: resolved_shop,
          pickup_type: params[:pickup_type],
          items: normalized_items,
          remark: params[:remark],
          contact_name: params[:contact_name],
          contact_phone: params[:contact_phone],
          address: params[:address]
        )

        present :order, result.order, with: API::V1::Entities::Order
        present :pay_params, result.pay_params
      end

      desc "我的订单（游标分页，before_id 取上一页最后一条的 id）"
      params do
        optional :before_id, type: Integer
        optional :per_page, type: Integer, default: 20, values: 1..50
      end
      get :orders do
        authenticate!

        scope = current_customer.orders.includes(order_items: :order_item_flavors).recent
        scope = scope.where("id < ?", params[:before_id]) if params[:before_id].present?
        orders = scope.limit(params[:per_page])

        present :orders, orders, with: API::V1::Entities::Order
        present :next_before_id, orders.size == params[:per_page] ? orders.last&.id : nil
      end

      desc "订单详情（前端支付后轮询用）"
      params do
        requires :id, type: Integer
      end
      get "orders/:id" do
        authenticate!

        # 越权一律 404：别店的单、别人的单都不给"存在但无权"的信号
        order = current_customer.orders.includes(order_items: :order_item_flavors).find_by(id: params[:id])
        error!({ code: "ORDER_NOT_FOUND", message: "订单不存在" }, 404) if order.nil?

        present :order, order, with: API::V1::Entities::Order
      end

      desc "取消未支付订单"
      params do
        requires :id, type: Integer
      end
      post "orders/:id/cancel" do
        authenticate!

        order = current_customer.orders.find_by(id: params[:id])
        error!({ code: "ORDER_NOT_FOUND", message: "订单不存在" }, 404) if order.nil?

        unless order.pending_payment?
          error!({ code: "ORDER_NOT_CANCELLABLE", message: "当前状态不能取消" }, 422)
        end

        # 先关微信侧再关本地：反过来的话，用户仍能付款而本地已取消
        begin
          ::WechatPay::Client.close(order.order_no)
        rescue ::WechatPay::Error => e
          Rails.logger.warn("取消订单时关单失败 order=#{order.order_no}：#{e.message}")
          error!({ code: "ORDER_CLOSE_FAILED", message: "取消失败，请稍后重试" }, 502)
        end

        order.cancel!(by: "customer", reason: "顾客取消")
        order.release_stock!

        present :order, order, with: API::V1::Entities::Order
      end
    end
  end
end
