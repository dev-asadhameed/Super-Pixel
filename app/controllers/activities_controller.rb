class ActivitiesController < TenantController
  def index
    @events = paginate(current_account.activity_events.includes(:lead).order(id: :desc))
  end
end
