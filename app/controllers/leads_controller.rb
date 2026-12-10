class LeadsController < TenantController
  def index
    @leads = current_account.leads.includes(:pixel, :latest_run).order(captured_at: :desc)
    @leads = @leads.search(params[:q]) if params[:q].present?
    @leads = @leads.with_outcome(params[:outcome]) if Lead::OUTCOMES.include?(params[:outcome])
    @leads = @leads.where(pixel: current_account.pixels.find_by(public_id: params[:pixel])) if params[:pixel].present?
    @leads = @leads.limit(200)
  end

  def show
    @lead = current_account.leads.find_by!(public_id: params[:id])
    @runs = @lead.verification_runs.order(id: :desc)
    @run = @runs.first
    @layer_results = @run ? @run.layer_results.sort_by { |result| Account::MODULES.index(result.layer) } : []
    @events = @lead.activity_events.order(:id)
  end
end
