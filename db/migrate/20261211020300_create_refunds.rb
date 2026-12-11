# 退款单。
#
# 微信退款是异步的：接口返回 SUCCESS 只代表受理成功，终态必须等退款回调或主动查单。
# 所以 status 从 pending 起，只有回调/查单确认才落到 success。
class CreateRefunds < ActiveRecord::Migration[8.1]
  def change
    create_table :refunds do |t|
      t.bigint :order_id, null: false
      t.bigint :payment_id, null: false
      t.string :out_refund_no, null: false
      t.string :refund_id
      t.integer :amount, null: false, default: 0
      t.string :reason
      # pending / success / failed
      t.string :status, null: false, default: "pending"
      t.json :notify_payload
      t.datetime :succeeded_at

      t.timestamps
    end

    add_index :refunds, :order_id
    add_index :refunds, :out_refund_no, unique: true
    add_index :refunds, :refund_id, unique: true

    add_foreign_key :refunds, :orders
    add_foreign_key :refunds, :payments
  end
end
