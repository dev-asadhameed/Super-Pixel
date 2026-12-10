class DashboardController < ApplicationController
  def show
    @account = Current.user.account
  end
end
