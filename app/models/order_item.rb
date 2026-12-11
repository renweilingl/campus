# 订单行。
#
# 除了 good_id 之外全是下单瞬间的快照：菜品改名改价、规格被删之后，
# 历史订单仍要能原样还原，所以这里不读 good 的价格字段来展示。
class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :good

  has_many :order_item_flavors, dependent: :destroy

  validates :good_name, presence: { message: "不能为空" }
  validates :unit, presence: { message: "不能为空" }
  validates :base_price, :flavors_amount, :unit_price, :item_amount,
            numericality: { only_integer: true, greater_than_or_equal_to: 0,
                            message: "必须是不小于 0 的整数" }
  validates :quantity, numericality: { only_integer: true, greater_than: 0, message: "必须大于 0" }

  # 没存 flavor_summary 的老数据/手工数据，按结构化口味现拼一份
  def flavor_text
    flavor_summary.presence || order_item_flavors.map(&:flavor_name).join("·")
  end

  # 详情页的「微辣·加蛋 ×2」这类描述
  def spec_and_flavor_text
    [ spec_name.presence, flavor_text.presence ].compact.join(" / ")
  end
end
