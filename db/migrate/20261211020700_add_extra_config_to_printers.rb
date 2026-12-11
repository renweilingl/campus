# 打印机厂商差异字段。
#
# 飞蛾要 USER + UKEY + SN 三个值，中午只要 device_id + key，现有 code/key 两列放不下。
# 与其每接一家厂商加一列，不如留一个 json 兜住差异：飞蛾把账号放 {"user": "..."}。
class AddExtraConfigToPrinters < ActiveRecord::Migration[8.1]
  def change
    add_column :printers, :extra_config, :json
  end
end
