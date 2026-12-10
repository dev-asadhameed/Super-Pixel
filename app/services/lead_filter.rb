class LeadFilter
  attr_reader :account, :query, :outcome, :pixel_id

  def initialize(account, params)
    @account = account
    @query = params[:q].presence
    @outcome = params[:outcome].presence_in(Lead::OUTCOMES)
    @pixel_id = params[:pixel].presence
  end

  def leads
    scope = account.leads.includes(:pixel, :latest_run).order(captured_at: :desc)
    scope = scope.search(query) if query
    scope = scope.with_outcome(outcome) if outcome
    scope = scope.where(pixel: account.pixels.find_by(public_id: pixel_id)) if pixel_id
    scope
  end
end
