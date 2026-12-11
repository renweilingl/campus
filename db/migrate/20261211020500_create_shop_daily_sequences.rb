# 门店取餐号的并发安全来源。
#
# 不用 MAX(pickup_no)+1：两个并发下单会读到同一个 MAX，撞号且无法事后修复。
# 这里一行对应「某店某天」，行锁内 +1，天然串行。
class CreateShopDailySequences < ActiveRecord::Migration[8.1]
  def change
    create_table :shop_daily_sequences do |t|
      t.bigint :shop_id, null: false
      t.date :biz_date, null: false
      t.integer :last_no, null: false, default: 0

      t.timestamps
    end

    add_index :shop_daily_sequences, [ :shop_id, :biz_date ], unique: true

    add_foreign_key :shop_daily_sequences, :shops
  end
end
