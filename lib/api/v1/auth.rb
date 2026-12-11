module API
  module V1
    class Auth < Base
      format :json

      helpers do
        # 并发首次登录时两个请求会同时判为 new_record，后写的那个撞唯一索引；
        # 撞了就重新按 openid 取一次，走老用户分支，别把 500 抛给小程序。
        def sign_in_or_register(session)
          attempts = 0

          begin
            customer = ::Customer.find_or_initialize_by(openid: session.openid)

            if customer.new_record?
              customer.nickname = params[:nickname].presence
              customer.avatar_url = params[:avatar_url].presence
              customer.save!
            elsif session.unionid.present? && customer.unionid.blank?
              # 多端打通后才有 unionid，拿到就补上，不要覆盖已有的
              customer.update_columns(unionid: session.unionid)
            end

            customer
          rescue ActiveRecord::RecordNotUnique
            attempts += 1
            retry if attempts < 2
            raise
          end
        end
      end

      # Grape 不会按类名自动加前缀，这里显式开一层，最终路径是 /api/v1/auth/wechat
      namespace :auth do
        desc "小程序登录：用 wx.login 的 code 换 token"
        params do
          requires :code, type: String, desc: "wx.login 返回的临时凭证，只能用一次"
          optional :nickname, type: String, desc: "用户授权后带来的昵称"
          optional :avatar_url, type: String, desc: "用户授权后带来的头像"
        end
        post :wechat do
          session = Wechat::SessionClient.call(params[:code])
          customer = sign_in_or_register(session)

          unless customer.enabled?
            error!({ code: "CUSTOMER_DISABLED", message: "账号已被禁用，请联系商家" }, 403)
          end

          customer.touch_login!

          {
            token: CustomerToken.issue(customer),
            customer: API::V1::Entities::Customer.represent(customer)
          }
        end
      end
    end
  end
end
