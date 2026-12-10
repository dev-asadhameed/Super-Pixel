class LeadsController < TenantController
  def index
    @leads = LeadFilter.new(current_account, params.permit(:q, :outcome, :pixel)).leads.limit(PAGE_SIZE)
  end

  def show
    @lead = current_account.leads.find_by!(public_id: params[:id])
    @runs = @lead.verification_runs.order(id: :desc)
    @run = @runs.first
    @layer_results = @run ? @run.layer_results.sort_by { |result| Layers::NAMES.index(result.layer) } : []
    @events = @lead.activity_events.order(:id)
  end
end
