class DashboardController < ApplicationController
  def show
    return redirect_to admin_accounts_path if Current.user.super_admin?

    @account = current_account
  end
end
