# 订单主表。
#
# 归属是 shop + customer：刻意不加 user_id（其它表都带了冗余 user_id），
# 订单属于门店而非某个人，店主换绑门店时历史订单不能跟着换主人。
# 金额一律整数分，与 shops / goods 的既有约定一致。
class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.bigint :shop_id, null: false
      t.bigint :customer_id, null: false

      # 业务单号，同时作为微信支付 out_trade_no（微信限 6-32 位 [0-9A-Za-z_-|*]）
      t.string :order_no, null: false
      # 门店当日取餐号：校园场景顾客只认这个，取号走 shop_daily_sequences 的原子自增
      t.integer :pickup_no

      t.string :status, null: false, default: "pending_payment"
      t.string :pickup_type, null: false, default: "pickup"

      # 金额快照：店主改打包费/配送费后，历史账单不能跟着变
      t.integer :goods_amount, null: false, default: 0
      t.integer :packaging_fee, null: false, default: 0
      t.integer :delivery_fee, null: false, default: 0
      t.integer :discount_amount, null: false, default: 0
      t.integer :total_amount, null: false, default: 0

      # 收货信息快照：地址改了删了，订单仍要能留痕
      t.string :contact_name
      t.string :contact_phone
      t.string :address
      t.string :remark, limit: 200

      # 状态时间戳：按发生顺序排，读代码时能直接看出流程
      t.datetime :expire_at
      t.datetime :paid_at
      t.datetime :accepted_at
      t.datetime :ready_at
      t.datetime :completed_at
      t.datetime :cancelled_at
      t.datetime :closed_at
      # 库存回补的幂等开关：有值就不再补第二次
      t.datetime :stock_released_at

      t.string :cancel_reason
      t.string :cancel_by

      # 微信支付订单号，回调写入；唯一索引是重复回调的最后一道闸
      t.string :transaction_id

      t.timestamps
    end

    add_index :orders, :order_no, unique: true
    add_index :orders, :transaction_id, unique: true
    # 商家端按状态分区 + 按时间倒序，最常用的两个组合
    add_index :orders, [ :shop_id, :status, :created_at ]
    add_index :orders, [ :shop_id, :created_at ]
    # 取餐号按门店和当天展示，顺便兜住「同店同日不重号」的核对
    add_index :orders, [ :shop_id, :pickup_no, :created_at ]
    # 顾客端「我的订单」游标分页
    add_index :orders, [ :customer_id, :created_at ]

    add_foreign_key :orders, :shops
    add_foreign_key :orders, :customers
  end
end
