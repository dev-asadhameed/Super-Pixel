class LeadsController < TenantController
  def index
    @leads = current_account.leads.order(captured_at: :desc)
  end

  def show
    @lead = current_account.leads.find_by!(public_id: params[:id])
  end
end
