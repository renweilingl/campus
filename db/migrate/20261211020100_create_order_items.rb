# 订单行与行内口味。
#
# 所有价格字段都是下单瞬间的快照：菜品改价、规格被删之后，历史订单仍要能按原价还原。
# 所以 good_spec_id / flavor_id 只存 id 不加外键——店主删规格、删口味是合法操作。
class CreateOrderItems < ActiveRecord::Migration[8.1]
  def change
    create_table :order_items do |t|
      t.bigint :order_id, null: false
      t.bigint :good_id, null: false
      # 无规格菜品为 null；不加外键，规格可删，靠下面的快照字段还原
      t.bigint :good_spec_id

      # ---- 以下全是快照，不随商品表变化 ----
      t.string :good_name, null: false
      t.string :good_image_url
      t.string :unit, null: false
      t.string :spec_name
      t.integer :base_price, null: false, default: 0
      t.integer :flavors_amount, null: false, default: 0
      t.integer :unit_price, null: false, default: 0
      t.integer :quantity, null: false, default: 1
      t.integer :item_amount, null: false, default: 0

      # 给人看的合并描述，如「微辣·加蛋·少饭」；结构化数据在 order_item_flavors
      t.string :flavor_summary

      t.timestamps
    end

    add_index :order_items, :order_id
    add_index :order_items, :good_id

    add_foreign_key :order_items, :orders
    add_foreign_key :order_items, :goods

    create_table :order_item_flavors do |t|
      t.bigint :order_item_id, null: false
      t.bigint :flavor_group_id
      t.bigint :flavor_id
      t.string :group_name, null: false
      t.string :flavor_name, null: false
      t.integer :price, null: false, default: 0

      t.timestamps
    end

    add_index :order_item_flavors, :order_item_id
    add_index :order_item_flavors, [ :flavor_group_id, :flavor_id ]

    add_foreign_key :order_item_flavors, :order_items
  end
end
