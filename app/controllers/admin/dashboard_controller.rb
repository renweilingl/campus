module Admin
  class DashboardController < ApplicationController
    def show
      authorize [ :admin, :dashboard ], :show?

      @user = current_user
      @user_count = User.count
      @admin_count = User.admin.count
      # 有门店的账号才能管菜品、接打印任务，其余属于待分配
      @shop_count = Shop.count
    end
  end
end
