# 打印任务。
#
# 打印失败绝不阻断订单：本表就是重试队列，商家端「重新打印」再建一条。
# 所以不建 (order_id, printer_id) 唯一索引——同一单多次重打是正常操作。
class CreatePrintJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :print_jobs do |t|
      t.bigint :order_id, null: false
      t.bigint :printer_id, null: false
      # pending / printed / failed
      t.string :status, null: false, default: "pending"
      t.integer :attempts, null: false, default: 0
      t.string :last_error
      t.json :response
      t.datetime :printed_at

      t.timestamps
    end

    add_index :print_jobs, :order_id
    add_index :print_jobs, [ :status, :created_at ]

    add_foreign_key :print_jobs, :orders
    add_foreign_key :print_jobs, :printers
  end
end
