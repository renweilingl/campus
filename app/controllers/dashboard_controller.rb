class DashboardController < ApplicationController
  # 概览里最多列几条待补货菜品，再多就交给菜品页看
  ATTENTION_LIMIT = 5

  def show
    @user = current_user
    @shop = current_user.shop

    # 管理员账号可能没有门店，概览退化成「账号信息 + 去建门店」的引导页
    return if @shop.nil?

    goods = @shop.goods

    @goods_total = goods.count
    @goods_on_sale = goods.where(on_sale: true).count
    @goods_off_sale = @goods_total - @goods_on_sale
    @goods_sold_out = goods.where(stock: 0).count

    # 告警只看在售菜品：已下架的菜品缺货不需要补
    @attention_goods = goods.where(on_sale: true)
                            .where(stock: 0..Good::LOW_STOCK_THRESHOLD)
                            .order(:stock, :name)
    @attention_count = @attention_goods.count
    @attention_preview = @attention_goods.limit(ATTENTION_LIMIT)

    @categories_count = @shop.categories.count
    @printers_total = current_user.printers.count
    @printers_enabled = current_user.printers.where(enabled: true).count
    @hours = @shop.business_hours.order(:start_time)

    # 今日经营：订单进系统之后，概览的第一屏就该是「今天卖了多少、有没有单没接」。
    # 口径与订单工作台一致：取消/关闭不计入单量，营业额只算收到钱或已履约的单。
    orders = @shop.orders
    @today_orders_count = orders.today.where.not(status: %w[cancelled closed]).count
    @today_amount = orders.today.where(status: %w[paid accepted ready completed]).sum(:total_amount)
    @today_refunded = orders.today.where(status: "refunded").sum(:total_amount)
    @pending_orders_count = orders.pending_accept.count
    @overdue_orders_count = orders.pending_accept.where(paid_at: ..Order::ACCEPT_TIMEOUT.ago).count
  end
end
