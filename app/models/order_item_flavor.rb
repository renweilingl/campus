# 行内口味快照。
#
# 商家备餐要按口味聚类（"今天微辣 32 份"），退款按行退时也要知道每行的加价构成，
# 所以口味单独成表；order_items.flavor_summary 只是给前端省事的冗余展示字段。
class OrderItemFlavor < ApplicationRecord
  belongs_to :order_item

  validates :group_name, presence: { message: "不能为空" }
  validates :flavor_name, presence: { message: "不能为空" }
  validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0,
                                    message: "必须是不小于 0 的整数" }
end
