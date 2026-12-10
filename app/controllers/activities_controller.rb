class ActivitiesController < TenantController
  def index
    @events = current_account.activity_events.includes(:lead).order(id: :desc).limit(PAGE_SIZE)
  end
end
