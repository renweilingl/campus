class Customer < ApplicationRecord
  # 顾客只来自小程序，身份是 openid：没有密码，也不属于任何门店。
  # 刻意不和 users 合并——users 是商家账号，带 sorcery 密码、role 和「一人一店」唯一索引，
  # 两者数量级（几万人 vs 几十个商家）和生命周期都不同，混表会让每条 User 查询都要过滤角色。

  # 有订单的顾客不能删：订单是财务凭证，删人会留下一堆找不到主人的单。
  # 要封禁走 enabled=false，不是删记录。
  has_many :orders, dependent: :restrict_with_error

  PHONE_FORMAT = /\A1[3-9]\d{9}\z/

  validates :openid, presence: { message: "不能为空" },
                     uniqueness: { message: "已被占用" },
                     length: { maximum: 64, message: "不能超过 64 个字符" }
  validates :unionid, length: { maximum: 64, message: "不能超过 64 个字符" }, allow_blank: true
  validates :nickname, length: { maximum: 32, message: "不能超过 32 个字符" }, allow_blank: true
  validates :avatar_url, length: { maximum: 512, message: "不能超过 512 个字符" }, allow_blank: true
  validates :phone, format: { with: PHONE_FORMAT, message: "手机号格式不正确" }, allow_blank: true

  scope :enabled, -> { where(enabled: true) }

  def display_name
    nickname.presence || "微信用户"
  end

  # 登录成功时刷新。用 update_columns 跳过校验：历史脏数据（昵称超长之类）
  # 不该挡住登录，登录本身也不改业务字段。
  def touch_login!
    update_columns(last_login_at: Time.current, updated_at: Time.current)
  end
end
