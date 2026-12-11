class DashboardController < ApplicationController
  def show
    return redirect_to admin_accounts_path if current_user.super_admin?

    @account = current_account
  end
end
