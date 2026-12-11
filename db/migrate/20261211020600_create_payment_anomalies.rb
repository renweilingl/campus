# 支付异常留痕。
#
# 回调金额与订单金额对不上时绝不发货：落一条记录 + 告警，人工介入。
# 这类记录不会自动消失，所以单独一张表，别混进 payments 的日志字段。
class CreatePaymentAnomalies < ActiveRecord::Migration[8.1]
  def change
    create_table :payment_anomalies do |t|
      t.bigint :order_id, null: false
      t.integer :expected, null: false, default: 0
      t.integer :actual, null: false, default: 0
      t.json :payload
      t.boolean :resolved, null: false, default: false
      t.string :note

      t.timestamps
    end

    add_index :payment_anomalies, :order_id
    add_index :payment_anomalies, [ :resolved, :created_at ]

    add_foreign_key :payment_anomalies, :orders
  end
end
