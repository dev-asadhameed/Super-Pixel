module Admin
  class AccountsController < BaseController
    def index
      @accounts = Account.order(:name)
    end
  end
end
