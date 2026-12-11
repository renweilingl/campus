# 商家端订单工作台。
#
# 状态迁移不在这里做判断，一律走 Order 的显式方法（accept! / ready! / complete!），
# 控制器只负责"取记录 → 授权 → 调一次迁移 → redirect"。这样非法状态不会从 web 层漏进去。
class OrdersController < ApplicationController
  before_action :set_order, only: %i[show accept refuse ready complete refund print]

  # 店员把页面开着不刷新时，另一台设备可能已经把单推到了下一个状态。
  # 这时再点「接单」不该给一个 500，而是提示刷新——这是最常撞到的并发场景。
  rescue_from Order::InvalidTransition, with: :order_state_changed
  rescue_from OrderError, with: :order_action_rejected

  # 状态分区：待接单 / 制作中 / 待取餐 / 已结束
  STATUS_TABS = {
    "pending" => %w[paid],
    "making" => %w[accepted],
    "ready" => %w[ready],
    "done" => %w[completed cancelled closed refunded refund_failed],
    "unpaid" => %w[pending_payment]
  }.freeze

  PER_PAGE = 12

  def index
    authorize Order

    @tab = STATUS_TABS.key?(params[:status]) ? params[:status] : "pending"
    base = policy_scope(Order).where(status: STATUS_TABS[@tab])

    # 各分区角标：一次 group by 拿全，别为 5 个 tab 查 5 次
    @counts = policy_scope(Order).group(:status).count

    # 分页手写 offset/limit：will_paginate 4.0 的 ActiveRecord 扩展在 Rails 8.1 里
    # 已经失效（.page/.per 未定义），为一张列表页去修 gem 兼容不划算。
    # count 走不带 includes 的 base，避免联表把行数算重。
    @total_count = base.count
    @total_pages = [ (@total_count.to_f / PER_PAGE).ceil, 1 ].max
    @current_page = params[:page].to_i.clamp(1, @total_pages)
    @orders = base.includes(order_items: :order_item_flavors)
                  .recent
                  .offset((@current_page - 1) * PER_PAGE)
                  .limit(PER_PAGE)

    # 今日经营与待办：工作台顶部的数字，口径写在这里，详情页不再各算一遍
    today = policy_scope(Order).today
    @today_count = today.where.not(status: %w[cancelled closed]).count
    @today_amount = today.where(status: %w[paid accepted ready completed]).sum(:total_amount)
    @today_refunded = policy_scope(Order).where(status: "refunded").today.sum(:total_amount)
    @pending_count = @counts["paid"].to_i
    @overdue_orders = policy_scope(Order).pending_accept.where(paid_at: ..Order::ACCEPT_TIMEOUT.ago)
  end

  def show
    authorize @order
    @print_jobs = @order.print_jobs.includes(:printer).order(created_at: :desc)
    @refunds = @order.refunds.order(created_at: :desc)
  end

  def accept
    authorize @order
    @order.accept!
    redirect_to_workbench("已接单，取餐号 #{@order.pickup_label}")
  end

  # 拒单 = 自动全额退款：钱先退回去，再让订单进退款终态流程
  def refuse
    authorize @order
    unless @order.refundable?
      redirect_to order_path(@order), status: :see_other, alert: "该订单没有可退的支付记录"
      return
    end

    Orders::Refund.call(order: @order, reason: "商家拒单")
    redirect_to_workbench("已拒单并发起全额退款")
  rescue WechatPay::Error => e
    redirect_to order_path(@order), status: :see_other, alert: "退款未受理：#{e.message}"
  end

  def ready
    authorize @order
    @order.ready!
    redirect_to_workbench("已出餐，请提醒顾客取餐")
  end

  def complete
    authorize @order
    @order.complete!
    redirect_to_workbench("订单已完成")
  end

  def refund
    authorize @order
    Orders::Refund.call(order: @order, reason: params[:reason].presence || "商家退款")
    redirect_to order_path(@order), status: :see_other, notice: "已发起全额退款，微信确认后状态会变为已退款"
  rescue WechatPay::Error => e
    redirect_to order_path(@order), status: :see_other, alert: "退款未受理：#{e.message}"
  end

  # 重打不新建新的支付动作，只是把出票再跑一遍；失败会记在 print_jobs 里
  def print
    authorize @order
    PrintOrderJob.perform_later(@order.id)
    redirect_to order_path(@order), status: :see_other, notice: "已提交打印，可在打印记录里看结果"
  end

  private
    def set_order
      @order = Order.find(params[:id])
    end

    def order_state_changed
      redirect_to order_path(@order), status: :see_other,
                  alert: "订单状态已变化（当前：#{@order.reload.status_label}），请按最新状态操作"
    end

    def order_action_rejected(error)
      redirect_to order_path(@order), status: :see_other, alert: error.message
    end

    # 处理完回工作台，但保持处理前所在的分区，别把店员弹回"待接单"从头找。
    # 一律 303：PATCH/POST 之后的跳转必须让客户端改回 GET，否则跟着重发 PATCH 会 404。
    def redirect_to_workbench(message)
      redirect_to orders_path(status: params[:status].presence || "pending"),
                  status: :see_other, notice: message
    end
end
