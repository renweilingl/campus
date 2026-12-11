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
  end
end
