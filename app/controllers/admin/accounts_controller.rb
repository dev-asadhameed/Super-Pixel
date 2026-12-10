module Admin
  class AccountsController < BaseController
    def index
      @healths = Account.order(:name).map { |account| AccountHealth.new(account) }.sort
      @runs_today = VerificationRun.where(created_at: Time.current.all_day)
    end

    def show
      @account = Account.find_by!(slug: params[:id])
      @health = AccountHealth.new(@account)
      @entries = Page.new(@account.credit_ledger_entries.includes(verification_run: :lead).order(id: :desc), params[:page])
    end
  end
end
