module API
  module V1
    class Me < Base
      format :json

      desc "当前登录顾客"
      get :me do
        authenticate!
        present :customer, current_customer, with: API::V1::Entities::Customer
      end
    end
  end
end
