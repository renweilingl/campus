module ApplicationHelper
  # 顶栏左侧的栏目名，对齐设计图里白顶栏左边的标题（如“团购活动”）。
  # 按 controller_path 映射到栏目，而不是直接用页面 title，
  # 这样“编辑门店”“新增门店”等子页面顶栏仍然显示所属栏目“门店”。
  SECTION_TITLES = {
    "dashboard" => "控制台",
    "orders" => "订单管理",
    "shops" => "门店管理",
    "business_hours" => "营业时间",
    "categories" => "菜品分类",
    "goods" => "菜品列表",
    "printers" => "打印机管理",
    "good_specs" => "规格设置",
    "flavor_groups" => "口味分组",
    "flavors" => "口味",
    "my_shops" => "我的店铺",
    "admin/dashboard" => "管理后台",
    "admin/users" => "用户管理",
    "sessions" => "登录"
  }.freeze

  def current_section_title
    SECTION_TITLES.fetch(controller_path) { content_for(:title).presence || "Campus" }
  end

  # 金额一律整数分存储，展示层统一在这里转「元」并保留两位。
  # 别在视图里手写 / 100.0——四舍五入规则会各处不一致。
  def money(cents)
    format("%.2f", cents.to_i / 100.0)
  end

  # 订单状态徽章：颜色只表达"要不要现在处理"，不表达好坏
  ORDER_BADGE_CLASSES = {
    "pending_payment" => "layui-badge-rim",
    "paid" => "layui-badge layui-bg-orange",
    "accepted" => "layui-badge layui-bg-blue",
    "ready" => "layui-badge layui-bg-green",
    "completed" => "layui-badge-rim",
    "cancelled" => "layui-badge-rim",
    "closed" => "layui-badge-rim",
    "refunding" => "layui-badge layui-bg-orange",
    "refunded" => "layui-badge layui-bg-red",
    "refund_failed" => "layui-badge layui-bg-red"
  }.freeze

  def order_status_badge(order)
    content_tag(:span, order.status_label, class: ORDER_BADGE_CLASSES.fetch(order.status, "layui-badge-rim"))
  end

  # 待接单的红线提示：超过 ACCEPT_TIMEOUT 才有内容，正常单不显示噪声
  def order_wait_tag(order)
    return if order.paid_at.blank?

    minutes = order.waiting_minutes
    if order.accept_overdue?
      content_tag(:span, "超时 #{minutes} 分钟未接单", class: "campus-order-wait is-late")
    elsif %w[paid].include?(order.status)
      content_tag(:span, "已等 #{minutes} 分钟", class: "campus-order-wait")
    end
  end

  # 最近几天营业额的小走势不做了，但「今日订单」这类快捷计数要个统一入口
  def shop_pending_order_count
    shop = current_user.shop
    return 0 if shop.nil?

    shop.orders.pending_accept.count
  end

  # 备案号硬编码在这一处（footer 展示并链到工信部）；空串表示号码还没给，
  # footer 只渲染版权行，号码到了改这一行即可
  ICP_LICENSE = "".freeze

  def icp_license
    ICP_LICENSE
  end
end
