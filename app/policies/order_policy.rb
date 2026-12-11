class OrderPolicy < ApplicationPolicy
  # 没有门店的账号也能进列表（看到空状态提示），但看不到任何订单
  def index?
    true
  end

  # 订单是门店的经营数据：管理员没有跨店特权，只能看自己门店的
  def show?
    own_shop?
  end

  def accept?
    own_shop?
  end

  def refuse?
    own_shop?
  end

  def ready?
    own_shop?
  end

  def complete?
    own_shop?
  end

  def print?
    own_shop?
  end

  # 只有真的收到钱、且还没进终态的单才能退。
  # 待接单（paid）不走这里——那是「拒单退款」，语义不同，按钮也只该出现一个。
  def refund?
    own_shop? && record.refundable? && !record.paid?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      shop = user.shop
      return scope.none if shop.nil?

      scope.where(shop_id: shop.id)
    end
  end

  private
    def own_shop?
      shop = user.shop
      shop.present? && record.shop_id == shop.id
    end
end
