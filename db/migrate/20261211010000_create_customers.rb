class CreateCustomers < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      # 小程序 AppID 下的用户唯一标识，登录后由 code2session 换来，是顾客的唯一身份
      t.string :openid, null: false
      # 同一微信开放平台下多端打通才有，不是所有情况都拿得到，所以可空
      t.string :unionid
      # 授权手机号，可空：先能下单，再引导补手机号
      t.string :phone
      t.string :nickname
      t.string :avatar_url
      # 风控/拉黑开关，禁用后签发的 token 立即失效（CustomerToken.verify 只查 enabled）
      t.boolean :enabled, null: false, default: true
      t.datetime :last_login_at

      t.timestamps
    end

    # 一个 openid 只能对应一个顾客，登录时靠它 find_or_initialize_by
    add_index :customers, :openid, unique: true
    add_index :customers, :unionid
    add_index :customers, :phone
  end
end
