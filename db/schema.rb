# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_11_020700) do
  create_table "business_hours", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.time "start_time", null: false
    t.time "end_time", null: false
    t.bigint "shop_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["shop_id"], name: "index_business_hours_on_shop_id"
  end

  create_table "categories", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "visible", default: true, null: false
    t.boolean "must_order", default: false, null: false
    t.integer "recommend", default: 0, null: false
    t.bigint "user_id", null: false
    t.bigint "shop_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["shop_id", "name"], name: "index_categories_on_shop_id_and_name", unique: true
    t.index ["shop_id"], name: "index_categories_on_shop_id"
    t.index ["user_id"], name: "index_categories_on_user_id"
  end

  create_table "customers", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "openid", null: false
    t.string "unionid"
    t.string "phone"
    t.string "nickname"
    t.string "avatar_url"
    t.boolean "enabled", default: true, null: false
    t.datetime "last_login_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["openid"], name: "index_customers_on_openid", unique: true
    t.index ["phone"], name: "index_customers_on_phone"
    t.index ["unionid"], name: "index_customers_on_unionid"
  end

  create_table "flavor_groups", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "multi_select", default: false, null: false
    t.integer "min_select", default: 1, null: false
    t.integer "max_select", default: 1, null: false
    t.integer "recommend", default: 0, null: false
    t.bigint "good_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["good_id", "name"], name: "index_flavor_groups_on_good_id_and_name", unique: true
    t.index ["good_id"], name: "index_flavor_groups_on_good_id"
  end

  create_table "flavors", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.integer "price", default: 0, null: false
    t.integer "recommend", default: 0, null: false
    t.bigint "flavor_group_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["flavor_group_id", "name"], name: "index_flavors_on_flavor_group_id_and_name", unique: true
    t.index ["flavor_group_id"], name: "index_flavors_on_flavor_group_id"
  end

  create_table "good_specs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.integer "price", default: 0, null: false
    t.integer "recommend", default: 0, null: false
    t.bigint "good_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["good_id", "name"], name: "index_good_specs_on_good_id_and_name", unique: true
    t.index ["good_id"], name: "index_good_specs_on_good_id"
  end

  create_table "goods", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.integer "price", default: 0, null: false
    t.integer "recommend", default: 0, null: false
    t.string "unit", null: false
    t.integer "stock", default: 0, null: false
    t.boolean "on_sale", default: true, null: false
    t.boolean "must_order", default: false, null: false
    t.string "image_url"
    t.bigint "user_id", null: false
    t.bigint "shop_id", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_goods_on_category_id"
    t.index ["shop_id", "name"], name: "index_goods_on_shop_id_and_name", unique: true
    t.index ["shop_id"], name: "index_goods_on_shop_id"
    t.index ["user_id"], name: "index_goods_on_user_id"
  end

  create_table "order_item_flavors", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_item_id", null: false
    t.bigint "flavor_group_id"
    t.bigint "flavor_id"
    t.string "group_name", null: false
    t.string "flavor_name", null: false
    t.integer "price", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["flavor_group_id", "flavor_id"], name: "index_order_item_flavors_on_flavor_group_id_and_flavor_id"
    t.index ["order_item_id"], name: "index_order_item_flavors_on_order_item_id"
  end

  create_table "order_items", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "good_id", null: false
    t.bigint "good_spec_id"
    t.string "good_name", null: false
    t.string "good_image_url"
    t.string "unit", null: false
    t.string "spec_name"
    t.integer "base_price", default: 0, null: false
    t.integer "flavors_amount", default: 0, null: false
    t.integer "unit_price", default: 0, null: false
    t.integer "quantity", default: 1, null: false
    t.integer "item_amount", default: 0, null: false
    t.string "flavor_summary"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["good_id"], name: "index_order_items_on_good_id"
    t.index ["order_id"], name: "index_order_items_on_order_id"
  end

  create_table "orders", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "shop_id", null: false
    t.bigint "customer_id", null: false
    t.string "order_no", null: false
    t.integer "pickup_no"
    t.string "status", default: "pending_payment", null: false
    t.string "pickup_type", default: "pickup", null: false
    t.integer "goods_amount", default: 0, null: false
    t.integer "packaging_fee", default: 0, null: false
    t.integer "delivery_fee", default: 0, null: false
    t.integer "discount_amount", default: 0, null: false
    t.integer "total_amount", default: 0, null: false
    t.string "contact_name"
    t.string "contact_phone"
    t.string "address"
    t.string "remark", limit: 200
    t.datetime "expire_at"
    t.datetime "paid_at"
    t.datetime "accepted_at"
    t.datetime "ready_at"
    t.datetime "completed_at"
    t.datetime "cancelled_at"
    t.datetime "closed_at"
    t.datetime "stock_released_at"
    t.string "cancel_reason"
    t.string "cancel_by"
    t.string "transaction_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id", "created_at"], name: "index_orders_on_customer_id_and_created_at"
    t.index ["order_no"], name: "index_orders_on_order_no", unique: true
    t.index ["shop_id", "created_at"], name: "index_orders_on_shop_id_and_created_at"
    t.index ["shop_id", "pickup_no", "created_at"], name: "index_orders_on_shop_id_and_pickup_no_and_created_at"
    t.index ["shop_id", "status", "created_at"], name: "index_orders_on_shop_id_and_status_and_created_at"
    t.index ["transaction_id"], name: "index_orders_on_transaction_id", unique: true
  end

  create_table "payment_anomalies", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.integer "expected", default: 0, null: false
    t.integer "actual", default: 0, null: false
    t.json "payload"
    t.boolean "resolved", default: false, null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_payment_anomalies_on_order_id"
    t.index ["resolved", "created_at"], name: "index_payment_anomalies_on_resolved_and_created_at"
  end

  create_table "payments", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.string "out_trade_no", null: false
    t.string "transaction_id"
    t.string "prepay_id"
    t.integer "amount", default: 0, null: false
    t.string "status", default: "pending", null: false
    t.json "notify_payload"
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_payments_on_order_id"
    t.index ["out_trade_no"], name: "index_payments_on_out_trade_no", unique: true
    t.index ["transaction_id"], name: "index_payments_on_transaction_id", unique: true
  end

  create_table "print_jobs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "printer_id", null: false
    t.string "status", default: "pending", null: false
    t.integer "attempts", default: 0, null: false
    t.string "last_error"
    t.json "response"
    t.datetime "printed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_print_jobs_on_order_id"
    t.index ["printer_id"], name: "fk_rails_b88c019cb3"
    t.index ["status", "created_at"], name: "index_print_jobs_on_status_and_created_at"
  end

  create_table "printers", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "brand", null: false
    t.string "name", null: false
    t.string "code", null: false
    t.string "key", null: false
    t.boolean "enabled", default: true, null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "extra_config"
    t.index ["code"], name: "index_printers_on_code", unique: true
    t.index ["user_id", "name"], name: "index_printers_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_printers_on_user_id"
  end

  create_table "refunds", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "payment_id", null: false
    t.string "out_refund_no", null: false
    t.string "refund_id"
    t.integer "amount", default: 0, null: false
    t.string "reason"
    t.string "status", default: "pending", null: false
    t.json "notify_payload"
    t.datetime "succeeded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_refunds_on_order_id"
    t.index ["out_refund_no"], name: "index_refunds_on_out_refund_no", unique: true
    t.index ["payment_id"], name: "fk_rails_25267b0e17"
    t.index ["refund_id"], name: "index_refunds_on_refund_id", unique: true
  end

  create_table "shop_daily_sequences", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "shop_id", null: false
    t.date "biz_date", null: false
    t.integer "last_no", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["shop_id", "biz_date"], name: "index_shop_daily_sequences_on_shop_id_and_biz_date", unique: true
  end

  create_table "shops", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name", null: false
    t.string "contact_phone", null: false
    t.integer "delivery_fee", default: 0, null: false
    t.integer "delivery_time", default: 0, null: false
    t.string "description"
    t.integer "mini_fee", default: 0, null: false
    t.integer "packaging_fee", default: 0, null: false
    t.boolean "status", default: true, null: false
    t.string "store_code", null: false
    t.string "mch_id"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["store_code"], name: "index_shops_on_store_code", unique: true
    t.index ["user_id"], name: "index_shops_on_user_id", unique: true
  end

  create_table "solid_queue_batch_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "phone", null: false
    t.string "crypted_password"
    t.string "salt"
    t.string "nickname"
    t.string "role", default: "user", null: false
    t.string "status", default: "enabled", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["phone"], name: "index_users_on_phone", unique: true
  end

  add_foreign_key "business_hours", "shops"
  add_foreign_key "categories", "shops"
  add_foreign_key "categories", "users"
  add_foreign_key "flavor_groups", "goods"
  add_foreign_key "flavors", "flavor_groups"
  add_foreign_key "good_specs", "goods"
  add_foreign_key "goods", "categories"
  add_foreign_key "goods", "shops"
  add_foreign_key "goods", "users"
  add_foreign_key "order_item_flavors", "order_items"
  add_foreign_key "order_items", "goods"
  add_foreign_key "order_items", "orders"
  add_foreign_key "orders", "customers"
  add_foreign_key "orders", "shops"
  add_foreign_key "payment_anomalies", "orders"
  add_foreign_key "payments", "orders"
  add_foreign_key "print_jobs", "orders"
  add_foreign_key "print_jobs", "printers"
  add_foreign_key "printers", "users"
  add_foreign_key "refunds", "orders"
  add_foreign_key "refunds", "payments"
  add_foreign_key "shop_daily_sequences", "shops"
  add_foreign_key "shops", "users"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
end
