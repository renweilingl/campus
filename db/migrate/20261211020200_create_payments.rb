# 支付流水。
#
# 一个订单可能有多条支付记录（首单超时关单后重新下单是另一单，不在这里），
# 但成功记录只会有一条——靠 transaction_id / out_trade_no 两个唯一索引兜住重复回调。
# notify_payload 存微信原始回调，是账对不上时唯一的证据链。
class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.bigint :order_id, null: false
      # 与 orders.order_no 一致，但独立存一份：支付域自洽，查单不必回订单表
      t.string :out_trade_no, null: false
      t.string :transaction_id
      t.string :prepay_id
      t.integer :amount, null: false, default: 0
      # pending / success / closed / failed
      t.string :status, null: false, default: "pending"
      t.json :notify_payload
      t.datetime :paid_at

      t.timestamps
    end

    add_index :payments, :order_id
    add_index :payments, :out_trade_no, unique: true
    add_index :payments, :transaction_id, unique: true

    add_foreign_key :payments, :orders
  end
end
